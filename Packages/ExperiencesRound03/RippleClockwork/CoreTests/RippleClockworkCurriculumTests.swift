// RippleClockworkCurriculumTests — feature R03-G02-03 T-R03G0203-006 (agent B) (FR-R03G0203-001, 002, 005 … 012;
// SC-R03G0203-001 … 008; clarifications 1 … 5; research D3 … D5; contracts/curriculum.md). The stored catalog
// (`ClockCurriculum.load()`, decoded once per process) is checked: 100 entries, 20 per band in band order, ids rc-001 …
// rc-100; per level the solver's `solveDetailed` finds the stored witness with exactly one solving setting at the
// minimal cost, the witness verifies with `RippleClockworkReplay.verify` within the budget and its contrast breaks the
// solution with the stored block; 0 duplicate fingerprints and geometry keys; on the 24 levels of clarification 2 (all
// of band 1 and the first 4 of band 2, at most 256 settings each) a brute force with the public judge finds no solving
// setting closer than the moves and exactly the target at that cost, and `PuzzleValidator.certify` with
// `RippleClockworkPuzzle` (uniqueness `.goal` within the moves) is valid with shortest == moves. Each band of the
// standard manifest is compiled once per process (a shared static per band; `PROBE curriculum-compile-seconds <s> band
// <b>`, no time assertion) and its entries encode byte for byte equal to the stored band; the stored file is the
// canonical encoding of what it decodes to; with `VC_WRITE_CURRICULUM=<path>` the full catalog is compiled and written
// there instead (the band comparisons are skipped). The digest equals a pinned constant ("RECORD" until two host runs
// agree; the test prints `PROBE curriculum-digest <value>`); another seed changes each band's first drawn recipe and no
// authored level; the first 2 entries of each band are the authored recipes in order with idea and note, and no entry
// uses a feature before its introduction; generated moves never decrease within a band and band medians rise strictly;
// palettes and variety values come from `LevelVarietyPlanner` within research D5's ranges; at least 6 refusals carry
// "r3-g02.curriculum"; a band with 1 attempt and an unreachable move range fails with `.exhausted`; seeds 0 and
// UInt64.max are accepted. Test time: one solve and three judgements per level, and the brute force and certify only on
// the 24 small levels (a judge with volumes costs about 27 ms in a debug build, research D3).
// Explicit types, plain loops.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import RippleClockworkCore

@Suite struct RippleClockworkCurriculumTests {
    typealias Curriculum = ClockCurriculum
    typealias Manifest = ClockCurriculumManifest
    typealias Compiler = RippleClockworkCompiler
    typealias Level = RippleClockworkLevel

    /// The pinned catalog digest; "RECORD" until two agreeing host runs (T-R03G0203-009).
    static let pinnedDigest: String = "e32f845485b4b54cb8f809625c7e437440819cd273508c84ed0051c454ed5d91"
    /// The variety palettes of research D5, in planner order.
    static let paletteOrder: [String] = ["brass", "tide", "ember", "aurora", "dusk"]
    /// The variety ranges of research D5.
    static let varietyRanges: [String: ClosedRange<Double>] = [
        "glow": 0.6...1.0, "hueShift": -0.08...0.08, "rippleScale": 0.8...1.2,
    ]
    /// The catalog index at which each idea is introduced (spec clarification 3, FR-R03G0203-008).
    static let introductions: [ClockIdea: Int] = [
        .oneDial: 0, .nodeOrder: 1, .twoDials: 20, .volume: 21, .ratio: 40, .threeDials: 60, .twoRatios: 80,
    ]
    /// The output path of the test-only write switch, or nil.
    static let writePath: String? = {
        guard let path = ProcessInfo.processInfo.environment["VC_WRITE_CURRICULUM"], !path.isEmpty else { return nil }
        return path
    }()

    // MARK: Shared work

    /// The stored catalog, decoded once per process.
    static let loaded: Result<Curriculum, ClockCurriculumError> = {
        do throws(ClockCurriculumError) {
            return .success(try Curriculum.load())
        } catch {
            return .failure(error)
        }
    }()

    /// A band's fresh entries and rejection counts.
    typealias BandPart = (entries: [ClockCurriculumEntry], rejections: [String: Int])

    /// Band 0 of the standard manifest, compiled once per process.
    static let band0: Result<BandPart, ClockCurriculumError> = timedBand(0)
    /// Band 1 of the standard manifest, compiled once per process.
    static let band1: Result<BandPart, ClockCurriculumError> = timedBand(1)
    /// Band 2 of the standard manifest, compiled once per process.
    static let band2: Result<BandPart, ClockCurriculumError> = timedBand(2)
    /// Band 3 of the standard manifest, compiled once per process.
    static let band3: Result<BandPart, ClockCurriculumError> = timedBand(3)
    /// Band 4 of the standard manifest, compiled once per process.
    static let band4: Result<BandPart, ClockCurriculumError> = timedBand(4)

    /// The shared compilation of `band` (entries and rejection counts).
    static func freshPart(_ band: Int) -> Result<BandPart, ClockCurriculumError> {
        switch band {
        case 0: band0
        case 1: band1
        case 2: band2
        case 3: band3
        default: band4
        }
    }

    /// The shared compilation of `band` (entries only).
    static func freshBand(_ band: Int) -> Result<[ClockCurriculumEntry], ClockCurriculumError> {
        freshPart(band).map { $0.entries }
    }

    /// Compiles `band` of the standard manifest, printing `PROBE curriculum-compile-seconds <s> band <band>`.
    static func timedBand(_ band: Int) -> Result<BandPart, ClockCurriculumError> {
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let result: Result<BandPart, ClockCurriculumError>
        do throws(ClockCurriculumError) {
            result = .success(try Compiler.compileDetailed(Manifest.standard, band: band))
        } catch {
            result = .failure(error)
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

    /// The standard manifest with another seed (same shapes and authored recipes).
    static func reseeded(_ seed: UInt64) -> Manifest? {
        let standard: Manifest = Manifest.standard
        do {
            return try Manifest(id: standard.id, seed: seed, shapes: standard.shapes, authored: standard.authored)
        } catch {
            return nil
        }
    }

    // MARK: Helpers

    /// The id of catalog index `index`: "rc-" and index + 1 in three digits.
    static func levelID(_ index: Int) -> String {
        let number: String = String(index + 1)
        return "rc-" + String(repeating: "0", count: max(0, 3 - number.count)) + number
    }

    /// The witness stored in `entry`, as `RippleClockworkReplay.verify` takes it.
    static func witness(_ entry: ClockCurriculumEntry) -> ClockWitness {
        ClockWitness(target: entry.target, moves: entry.moves, solvingSettings: entry.solvingSettings, work: 0,
                     contrast: entry.contrast, noContrast: entry.contrast == nil)
    }

    /// The number of settings of `level` (product of dial steps and allowed-ratio counts).
    static func settingsCount(_ level: Level) -> Int {
        var product: Int = 1
        for dial in level.dials { product *= dial.steps }
        for selector in level.ratios { product *= selector.allowed.count }
        return product
    }

    /// The setting after `setting` in odometer order (first dial fastest, then the selectors); wraps to all zero.
    static func advance(_ setting: inout ClockSettings, in level: Level) {
        for d in 0..<level.dials.count {
            setting.dialSteps[d] += 1
            if setting.dialSteps[d] < level.dials[d].steps { return }
            setting.dialSteps[d] = 0
        }
        for s in 0..<level.ratios.count {
            setting.ratioIndices[s] += 1
            if setting.ratioIndices[s] < level.ratios[s].allowed.count { return }
            setting.ratioIndices[s] = 0
        }
    }

    /// The refusal `body` throws, or nil when it succeeds.
    static func refusal(_ body: () throws(ClockCurriculumError) -> Void) -> ClockCurriculumError? {
        do {
            try body()
            return nil
        } catch {
            return error
        }
    }

    /// `shape` with another move range and attempt count.
    static func reshaped(_ shape: ClockBandShape, moves: ClosedRange<Int>, attempts: Int) -> ClockBandShape {
        ClockBandShape(name: shape.name, gears: shape.gears, dials: shape.dials, steps: shape.steps,
                       selectors: shape.selectors, ratioChoices: shape.ratioChoices, nodes: shape.nodes,
                       volumes: shape.volumes, moves: moves, slack: shape.slack, margin: shape.margin,
                       clearance: shape.clearance, attempts: attempts)
    }

    /// `recipe` with another note.
    static func renoted(_ recipe: ClockRecipe, note: String?) -> ClockRecipe {
        ClockRecipe(gears: recipe.gears, dials: recipe.dials, ratios: recipe.ratios, target: recipe.target,
                    nodeTicks: recipe.nodeTicks, margin: recipe.margin, volumes: recipe.volumes,
                    slack: recipe.slack, idea: recipe.idea, note: note)
    }

    /// The median of `values` (non-empty).
    static func median(_ values: [Int]) -> Double {
        let sorted: [Int] = values.sorted()
        let middle: Int = sorted.count / 2
        if sorted.count % 2 == 1 { return Double(sorted[middle]) }
        return Double(sorted[middle - 1] + sorted[middle]) / 2
    }

    /// The first recipe drawn for generated catalog index `index` of `shape` under `seed`: attempt k draws from
    /// `SeededRandom(derive(levelSeed(index), k))` with levelSeed(i) = derive(seed, i) (plan §Architecture).
    static func firstDrawn(_ shape: ClockBandShape, seed: UInt64, index: Int) -> ClockRecipe? {
        let levelSeed: UInt64 = SeedDerivation.derive(seed, index: UInt64(index))
        for attempt in 0..<max(0, shape.attempts) {
            var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(levelSeed, index: UInt64(attempt)))
            if let recipe = Compiler.generate(shape, random: &random) { return recipe }
        }
        return nil
    }

    // MARK: Catalog (SC-001, SC-003)

    @Test func catalogShapeAndIDs() throws {
        let catalog: Curriculum = try Self.catalog()
        #expect(catalog.id == "ripple-clockwork")
        #expect(catalog.id == Manifest.standard.id)
        #expect(catalog.seed == Manifest.standard.seed)
        #expect(catalog.entries.count == Manifest.bandCount * Manifest.perBand)
        for i in 0..<catalog.entries.count {
            let entry: ClockCurriculumEntry = catalog.entries[i]
            #expect(entry.index == i)
            #expect(entry.band == i / Manifest.perBand)
            #expect(entry.level.id == Self.levelID(i))
            #expect(entry.moveCount == entry.moves.count, "\(entry.level.id)")
            #expect(entry.moveCount >= 1, "\(entry.level.id)")
            #expect(entry.moveCount <= entry.level.budget, "\(entry.level.id)")
            #expect(entry.solvingSettings >= 1, "\(entry.level.id)")
            #expect(Self.settingsCount(entry.level) <= Manifest.maxSettings, "\(entry.level.id)")
        }
        #expect(Self.levelID(0) == "rc-001")
        #expect(Self.levelID(99) == "rc-100")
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

    // MARK: Uniqueness and witnesses (SC-002, SC-003)

    @Test(arguments: 0..<100) func uniqueMinimalAnswerAndWitness(index: Int) throws {
        let catalog: Curriculum = try Self.catalog()
        try #require(index < catalog.entries.count)
        let entry: ClockCurriculumEntry = catalog.entries[index]
        let level: Level = entry.level
        let id: String = level.id

        let detailed: (ClockSolveResult, Int) = try RippleClockworkSolver.solveDetailed(level,
                                                                                         budget: Compiler.workBudget)
        guard case .solved(let solved) = detailed.0 else {
            Issue.record("\(id) does not solve: \(detailed.0)")
            return
        }
        #expect(detailed.1 == 1, "\(id): \(detailed.1) solving settings at the minimal cost")
        #expect(solved.target == entry.target, "\(id)")
        #expect(solved.moves == entry.moves, "\(id)")
        #expect(solved.solvingSettings == entry.solvingSettings, "\(id)")
        #expect(solved.contrast == entry.contrast, "\(id)")

        #expect(RippleClockworkReplay.verify(level, witness: Self.witness(entry)), "\(id)")
        #expect(RippleClockworkField.judge(level, entry.target).isSolved, "\(id)")
        guard let contrast = entry.contrast else {
            Issue.record("\(id) has no contrast")
            return
        }
        let puzzle: RippleClockworkPuzzle = RippleClockworkPuzzle(level: level)
        guard let moved = puzzle.apply(contrast.move, to: entry.target) else {
            Issue.record("\(id): the contrast move is not legal")
            return
        }
        let judgement: ClockJudgement = RippleClockworkField.judge(level, moved)
        #expect(!judgement.isSolved, "\(id)")
        #expect(RippleClockworkPlay.block(of: judgement, in: level) == contrast.reason, "\(id)")
    }

    /// Clarification 2: indices 0 … 23 are band 1 and the first 4 levels of band 2 (at most 256 settings each).
    @Test(arguments: 0..<24) func bruteForceAndCertify(index: Int) throws {
        let catalog: Curriculum = try Self.catalog()
        try #require(index < catalog.entries.count)
        let entry: ClockCurriculumEntry = catalog.entries[index]
        let level: Level = entry.level
        let count: Int = Self.settingsCount(level)
        #expect(count <= 256, "\(level.id) has \(count) settings")
        guard count <= 256 else { return }

        // Only settings within the stored moves are judged: a closer solver or a second one at the moves fails.
        let start: ClockSettings = level.startSettings
        var setting: ClockSettings = ClockSettings(dialSteps: [Int](repeating: 0, count: level.dials.count),
                                                   ratioIndices: [Int](repeating: 0, count: level.ratios.count))
        var closer: Int = 0
        var atMinimum: [ClockSettings] = []
        for _ in 0..<count {
            let cost: Int = RippleClockworkSolver.cost(level, from: start, to: setting)
            if cost <= entry.moveCount && RippleClockworkField.judge(level, setting).isSolved {
                if cost < entry.moveCount { closer += 1 } else { atMinimum.append(setting) }
            }
            Self.advance(&setting, in: level)
        }
        #expect(closer == 0, "\(level.id): \(closer) solving settings closer than \(entry.moveCount)")
        #expect(atMinimum == [entry.target], "\(level.id): minimal solving settings \(atMinimum)")

        let puzzle: RippleClockworkPuzzle = RippleClockworkPuzzle(level: level)
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: entry.moveCount)
        let puzzleLevel: PuzzleLevel<RippleClockworkPuzzle> = try PuzzleLevel<RippleClockworkPuzzle>(
            rulesID: puzzle.rulesID, start: start, solution: entry.moves, uniqueness: .goal, budget: budget)
        let certificate: PuzzleCertificate = PuzzleValidator.certify(puzzleLevel, rules: puzzle)
        #expect(certificate.verdict == .valid, "\(level.id)")
        #expect(certificate.shortest == entry.moveCount, "\(level.id)")
    }

    // MARK: Digest and resource (SC-004)

    @Test func digestIsPinned() throws {
        let catalog: Curriculum = try Self.catalog()
        let digest: String = catalog.digest
        print("PROBE curriculum-digest \(digest)")
        #expect(digest.count == 64)
        if Self.pinnedDigest != "RECORD" {
            #expect(digest == Self.pinnedDigest)
        }
    }

    @Test(arguments: 0..<5) func bandEqualsFreshCompile(band: Int) throws {
        guard Self.writePath == nil else { return }
        let fresh: [ClockCurriculumEntry] = try Self.freshBand(band).get()
        let catalog: Curriculum = try Self.catalog()
        let lower: Int = band * Manifest.perBand
        try #require(catalog.entries.count >= lower + Manifest.perBand)
        var stored: [ClockCurriculumEntry] = []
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

    /// The stored rejection totals equal the sum of the five fresh bands' counts (T-R03G0203-016, FR-010).
    @Test func rejectionTotalsEqualFreshCompile() throws {
        guard Self.writePath == nil else { return }
        let catalog: Curriculum = try Self.catalog()
        var totals: [String: Int] = [:]
        for band in 0..<5 {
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
            let shape: ClockBandShape = standard.shapes[band]
            let first: ClockRecipe? = Self.firstDrawn(shape, seed: standard.seed, index: index)
            let second: ClockRecipe? = Self.firstDrawn(shape, seed: other.seed, index: index)
            #expect(first != nil && second != nil, "band \(band)")
            #expect(first != second, "band \(band): another seed draws the same first recipe")
            for position in 0..<Manifest.authoredPerBand {
                let entry: ClockCurriculumEntry = catalog.entries[band * Manifest.perBand + position]
                let recipe: ClockRecipe = other.authored[band * Manifest.authoredPerBand + position]
                let rebuilt: Level = try Compiler.level(from: recipe, id: entry.level.id, budget: entry.level.budget)
                #expect(rebuilt == entry.level, "\(entry.level.id)")
            }
        }
    }

    // MARK: Teaching (SC-005)

    @Test func authoredLevelsOpenEachBand() throws {
        let catalog: Curriculum = try Self.catalog()
        let authored: [ClockRecipe] = Manifest.standard.authored
        for band in 0..<Manifest.bandCount {
            for position in 0..<Manifest.perBand {
                let entry: ClockCurriculumEntry = catalog.entries[band * Manifest.perBand + position]
                guard position < Manifest.authoredPerBand else {
                    #expect(entry.idea == nil && entry.note == nil, "\(entry.level.id)")
                    continue
                }
                let recipe: ClockRecipe = authored[band * Manifest.authoredPerBand + position]
                #expect(entry.idea != nil && entry.idea == recipe.idea, "\(entry.level.id)")
                #expect(entry.note != nil && entry.note == recipe.note, "\(entry.level.id)")
                #expect((entry.note ?? "").count <= Manifest.maxNoteLength, "\(entry.level.id)")
                let rebuilt: Level = try Compiler.level(from: recipe, id: entry.level.id, budget: entry.level.budget)
                #expect(rebuilt == entry.level, "\(entry.level.id)")
                #expect(entry.level.startSettings != entry.target, "\(entry.level.id)")
            }
        }
    }

    @Test func noFeatureBeforeItsIntroduction() throws {
        let catalog: Curriculum = try Self.catalog()
        for (idea, index) in Self.introductions {
            #expect(catalog.entries[index].idea == idea, "\(idea) is introduced at \(index)")
        }
        for entry in catalog.entries {
            let used: Set<ClockIdea> = Compiler.ideas(entry.level)
            #expect(used.contains(.oneDial), "\(entry.level.id)")
            for idea in used where idea != .practice {
                let introduced: Int = Self.introductions[idea] ?? Int.max
                #expect(introduced <= entry.index, "\(entry.level.id) uses \(idea) before \(introduced)")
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
            let shape: ClockBandShape = Manifest.standard.shapes[band]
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
        var seeds: [UInt64] = []
        var bands: [Int] = []
        for entry in catalog.entries {
            #expect(palettes.contains(entry.palette), "\(entry.level.id) palette \(entry.palette)")
            #expect(Set(entry.variety.keys) == Set(Self.varietyRanges.keys), "\(entry.level.id)")
            for (name, range) in Self.varietyRanges {
                let value: Double = entry.variety[name] ?? .nan
                #expect(range.contains(value), "\(entry.level.id) \(name) \(value)")
            }
            seeds.append(SeedDerivation.derive(catalog.seed, index: UInt64(entry.index)))
            bands.append(entry.band)
        }
        let spec: VarietySpec = try VarietySpec(
            scope: "r03-g02", palettes: Self.paletteOrder,
            ranges: [VarietyRange(name: "glow", lower: 0.6, upper: 1.0),
                     VarietyRange(name: "hueShift", lower: -0.08, upper: 0.08),
                     VarietyRange(name: "rippleScale", lower: 0.8, upper: 1.2)])
        let planned: [LevelVariety] = LevelVarietyPlanner.plan(spec, seeds: seeds, bands: bands)
        #expect(planned.count == catalog.entries.count)
        for index in 0..<min(planned.count, catalog.entries.count) {
            let entry: ClockCurriculumEntry = catalog.entries[index]
            #expect(entry.palette == planned[index].paletteID, "\(entry.level.id)")
            #expect(entry.variety == planned[index].values, "\(entry.level.id)")
        }
    }

    // MARK: Refusals and exhaustion (SC-007)

    @Test func refusalsCarryTheReasonCode() {
        let standard: Manifest = Manifest.standard
        var shapes4: [ClockBandShape] = standard.shapes
        shapes4.removeLast()
        var authored9: [ClockRecipe] = standard.authored
        authored9.removeLast()
        var longNote: [ClockRecipe] = standard.authored
        longNote[0] = Self.renoted(longNote[0], note: String(repeating: "n", count: 81))
        var noAttempts: [ClockBandShape] = standard.shapes
        noAttempts[0] = Self.reshaped(noAttempts[0], moves: noAttempts[0].moves, attempts: 0)

        let empty: Curriculum = Curriculum(id: "refusal", seed: 1, entries: [], rejections: [:])
        let text: String = String(decoding: empty.encoded(), as: UTF8.self)
        let schemaTwo: Data = Data(text.replacingOccurrences(of: "\"schema\":1", with: "\"schema\":2").utf8)
        let zeros: String = String(repeating: "0", count: 64)
        let tampered: Data = Data(text.replacingOccurrences(of: empty.digest, with: zeros).utf8)
        let malformed: Data = Data("{\"schema\":1,\"entries\":[".utf8)
        let placeholder: Data = Data("{}\n".utf8)

        var cases: [(ClockCurriculumError?, ClockCurriculumError)] = []
        cases.append((Self.refusal { () throws(ClockCurriculumError) in
            _ = try Manifest(id: "Ripple_Clockwork", seed: 1, shapes: standard.shapes, authored: standard.authored)
        }, .manifest("id")))
        cases.append((Self.refusal { () throws(ClockCurriculumError) in
            _ = try Manifest(id: "ripple-clockwork", seed: 1, shapes: shapes4, authored: standard.authored)
        }, .manifest("shapes")))
        cases.append((Self.refusal { () throws(ClockCurriculumError) in
            _ = try Manifest(id: "ripple-clockwork", seed: 1, shapes: standard.shapes, authored: authored9)
        }, .manifest("authored")))
        cases.append((Self.refusal { () throws(ClockCurriculumError) in
            _ = try Manifest(id: "ripple-clockwork", seed: 1, shapes: standard.shapes, authored: longNote)
        }, .recipe(index: 0, reason: "note")))
        cases.append((Self.refusal { () throws(ClockCurriculumError) in
            _ = try Manifest(id: "ripple-clockwork", seed: 1, shapes: noAttempts, authored: standard.authored)
        }, .shape(band: 0, reason: "attempts")))
        cases.append((Self.refusal { () throws(ClockCurriculumError) in _ = try Curriculum.decode(schemaTwo) },
                      .schema(2)))
        cases.append((Self.refusal { () throws(ClockCurriculumError) in _ = try Curriculum.decode(tampered) },
                      .digest))
        cases.append((Self.refusal { () throws(ClockCurriculumError) in _ = try Curriculum.decode(malformed) },
                      .resource))
        cases.append((Self.refusal { () throws(ClockCurriculumError) in _ = try Curriculum.decode(placeholder) },
                      .resource))

        #expect(cases.count >= 6)
        for (found, expected) in cases {
            #expect(found == expected)
            #expect(found?.reasonCode == "r3-g02.curriculum")
        }
        let accepted: ClockCurriculumError? = Self.refusal { () throws(ClockCurriculumError) in
            _ = try Curriculum.decode(empty.encoded())
        }
        #expect(accepted == nil)
    }

    @Test func oneAttemptBandIsExhausted() throws {
        let standard: Manifest = Manifest.standard
        var shapes: [ClockBandShape] = standard.shapes
        // One dial of 16 steps is at most 8 moves from any target, so 25 … 30 moves cannot be drawn or accepted.
        shapes[0] = Self.reshaped(shapes[0], moves: 25...30, attempts: 1)
        let manifest: Manifest = try Manifest(id: standard.id, seed: standard.seed, shapes: shapes,
                                              authored: standard.authored)
        let found: ClockCurriculumError? = Self.refusal { () throws(ClockCurriculumError) in
            _ = try Compiler.compileBand(manifest, band: 0)
        }
        #expect(found?.reasonCode == "r3-g02.curriculum")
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

    @Test func extremeSeedsAreAccepted() {
        let zero: Manifest? = Self.reseeded(0)
        let largest: Manifest? = Self.reseeded(UInt64.max)
        #expect(zero?.seed == 0)
        #expect(largest?.seed == UInt64.max)
    }

    @Test func standardManifestShape() {
        let standard: Manifest = Manifest.standard
        #expect(standard.id == "ripple-clockwork")
        #expect(standard.seed == 0x5249_504C_4543_4C4B)
        #expect(standard.shapes.count == 5)
        #expect(standard.authored.count == 10)
        var names: [String] = []
        for shape in standard.shapes { names.append(shape.name) }
        #expect(names == ["first-dial", "two-dials", "ratio", "three-dials", "two-ratios"])
        // Spec clarification 4: gears, dials (steps), selectors (ratios each), nodes, volumes, moves, slack.
        let gears: [ClosedRange<Int>] = [2...2, 2...3, 3...3, 3...4, 4...4]
        let dials: [Int] = [1, 2, 2, 3, 3]
        let steps: [[Int]] = [[16], [8, 16], [8, 16], [8], [8]]
        let selectors: [Int] = [0, 0, 1, 1, 2]
        let nodes: [ClosedRange<Int>] = [1...2, 2...2, 2...3, 2...3, 3...4]
        let volumes: [ClosedRange<Int>] = [0...0, 0...1, 1...2, 1...3, 2...4]
        let moves: [ClosedRange<Int>] = [2...6, 3...10, 4...12, 6...13, 8...14]
        let slack: [Int] = [4, 3, 3, 2, 2]
        let settings: [Int] = [16, 256, 768, 1_024, 2_048]
        for band in 0..<standard.shapes.count {
            let shape: ClockBandShape = standard.shapes[band]
            #expect(shape.gears == gears[band], "band \(band)")
            #expect(shape.dials == dials[band], "band \(band)")
            #expect(shape.steps == steps[band], "band \(band)")
            #expect(shape.selectors == selectors[band], "band \(band)")
            #expect(shape.nodes == nodes[band], "band \(band)")
            #expect(shape.volumes == volumes[band], "band \(band)")
            #expect(shape.moves == moves[band], "band \(band)")
            #expect(shape.slack == slack[band], "band \(band)")
            var largest: Int = 1
            for _ in 0..<shape.dials { largest *= shape.steps.max() ?? 1 }
            for _ in 0..<shape.selectors { largest *= shape.ratioChoices }
            #expect(largest == settings[band], "band \(band)")
        }
        #expect(standard.shapes[2].ratioChoices == 3)
        #expect(standard.shapes[3].ratioChoices == 2)
        #expect(standard.shapes[4].ratioChoices == 2)
        var ideas: [ClockIdea?] = []
        for recipe in standard.authored { ideas.append(recipe.idea) }
        let expected: [ClockIdea?] = [.oneDial, .nodeOrder, .twoDials, .volume, .ratio, .practice,
                                      .threeDials, .practice, .twoRatios, .practice]
        #expect(ideas == expected)
        for recipe in standard.authored {
            let note: String = recipe.note ?? ""
            #expect(!note.isEmpty && note.count <= Manifest.maxNoteLength, "\(note)")
        }
    }
}
