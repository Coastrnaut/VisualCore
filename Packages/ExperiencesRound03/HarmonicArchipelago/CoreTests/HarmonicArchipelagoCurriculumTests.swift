// HarmonicArchipelagoCurriculumTests — feature R03-G04-03 T-R03G0403-010 (agent C) (FR-R03G0403-001 … 012;
// SC-R03G0403-001 … 007; clarifications 1 … 5; research D4 … D8; contracts/curriculum.md). The stored catalog
// (`ArchipelagoCurriculum.load()`, decoded once per process) is checked: 100 entries, 20 per band in band order, ids
// ha-001 … ha-100; per level the solver finds the stored witness with exactly one solving setting in the whole space
// and a certificate that `HarmonicArchipelagoReplay.verifyCertificate` re-checks to 1, the witness verifies with
// `HarmonicArchipelagoReplay.verify`, its tunes played on a fresh `HarmonicArchipelagoPlay` and committed solve within
// the budget, and the contrast breaks the solution with the stored reason; 0 duplicate fingerprints and geometry
// keys; on bands 1–4 (80 levels, at most 4,096 settings each) a brute force with the public judge finds exactly the
// target, and `PuzzleValidator.certify` with `HarmonicArchipelagoPuzzle` (uniqueness `.goal` within the tunes) is
// valid with shortest == tunes. The 10 authored recipes pass the compiler's acceptance on their own (one solving
// setting; fewest tunes designed with a model of the judge: 3, 2, 4, 6, 6, 9, 10, 12, 8, 12) and use their idea and no
// later one; the storm level without its volume and both clearance levels without their clearance have 2 solving
// settings. Each band of the standard manifest is compiled once per process (a shared static per band; `PROBE
// curriculum-compile-seconds <s> band <b>`, no time assertion) and its entries encode byte for byte equal to the
// stored band; the stored file is the canonical encoding of what it decodes to; with `VC_WRITE_CURRICULUM=<path>` the
// full catalog is compiled and written there instead (the band comparisons are skipped). The digest equals a pinned
// constant ("RECORD" until two host runs agree; the test prints `PROBE curriculum-digest <value>`); another seed
// changes each band's first drawn recipe and no authored level; the first 2 entries of each band are the authored
// recipes in order with idea and note, and no entry uses an idea before its introduction; generated tunes never
// decrease within a band and band medians rise strictly; palettes and variety values equal `LevelVarietyPlanner.plan`
// of the compiler's variety specification (research D8); at least 6 refusals carry "r3-g04.curriculum"; a band with 1
// attempt and an unreachable tune range fails with `.exhausted`; seeds 0 and UInt64.max are accepted.
// Explicit types, plain loops, typed throws through `Result`.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import HarmonicArchipelagoCore

@Suite struct HarmonicArchipelagoCurriculumTests {
    typealias Curriculum = ArchipelagoCurriculum
    typealias Manifest = ArchipelagoCurriculumManifest
    typealias Compiler = HarmonicArchipelagoCompiler
    typealias Level = HarmonicArchipelagoLevel
    typealias Entry = ArchipelagoCurriculumEntry
    typealias Move = HarmonicArchipelagoPuzzle.Move

    /// The pinned catalog digest; "RECORD" until two agreeing host runs (T-R03G0403-013).
    static let pinnedDigest: String = "552e690df96243839420938270695ffc18610afce1f349d764dd2628af5c80b2"
    /// The variety palettes of research D8, in planner order.
    static let paletteOrder: [String] = ["lagoon", "aurora", "ember", "tidal", "dusk"]
    /// The variety ranges of research D8.
    static let varietyRanges: [String: ClosedRange<Double>] = [
        "glow": 0.6...1.0, "hueShift": -0.08...0.08, "membraneScale": 0.8...1.2,
    ]
    /// The catalog index at which each idea is introduced (spec clarification 3, data model).
    static let introductions: [ArchipelagoIdea: Int] = [
        .oneBridge: 0, .tuneBack: 1, .sharedIsland: 20, .storm: 21, .clearance: 40, .overtone: 60, .drift: 80,
    ]
    /// The idea each band teaches last (the one a `practice` level repeats).
    static let bandIdeas: [ArchipelagoIdea] = [.tuneBack, .storm, .clearance, .overtone, .drift]
    /// The fewest tunes of the authored recipes, measured with the model of the judge (research D7).
    static let authoredTunes: [Int] = [3, 2, 4, 6, 6, 9, 10, 12, 8, 12]
    /// The fewest moves (changed controls) of the authored recipes, measured with the model of the judge.
    static let authoredMoves: [Int] = [2, 2, 4, 4, 4, 6, 6, 6, 8, 8]
    /// The −1 tunes of the authored witnesses, measured with the model of the judge.
    static let authoredBackTunes: [Int] = [0, 2, 3, 2, 1, 2, 0, 0, 5, 2]
    /// The largest setting count checked by the brute force (bands 1–4 stay within it; the judgement digest's limit).
    static let bruteForceCap: Int = 4_096
    /// The output path of the test-only write switch, or nil.
    static let writePath: String? = {
        guard let path = ProcessInfo.processInfo.environment["VC_WRITE_CURRICULUM"], !path.isEmpty else { return nil }
        return path
    }()

    // MARK: Shared work

    /// The stored catalog, decoded once per process.
    static let loaded: Result<Curriculum, ArchipelagoCurriculumError> = Result {
        () throws(ArchipelagoCurriculumError) in
        try Curriculum.load()
    }

    /// A band's fresh entries and rejection counts.
    typealias BandPart = (entries: [Entry], rejections: [String: Int])

    /// Band 0 of the standard manifest, compiled once per process.
    static let band0: Result<BandPart, ArchipelagoCurriculumError> = timedBand(0)
    /// Band 1 of the standard manifest, compiled once per process.
    static let band1: Result<BandPart, ArchipelagoCurriculumError> = timedBand(1)
    /// Band 2 of the standard manifest, compiled once per process.
    static let band2: Result<BandPart, ArchipelagoCurriculumError> = timedBand(2)
    /// Band 3 of the standard manifest, compiled once per process.
    static let band3: Result<BandPart, ArchipelagoCurriculumError> = timedBand(3)
    /// Band 4 of the standard manifest, compiled once per process.
    static let band4: Result<BandPart, ArchipelagoCurriculumError> = timedBand(4)

    /// The shared compilation of `band` (entries and rejection counts).
    static func freshPart(_ band: Int) -> Result<BandPart, ArchipelagoCurriculumError> {
        switch band {
        case 0: band0
        case 1: band1
        case 2: band2
        case 3: band3
        default: band4
        }
    }

    /// Compiles `band` of the standard manifest, printing `PROBE curriculum-compile-seconds <s> band <band>`.
    static func timedBand(_ band: Int) -> Result<BandPart, ArchipelagoCurriculumError> {
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let result: Result<BandPart, ArchipelagoCurriculumError> = Result { () throws(ArchipelagoCurriculumError) in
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
        let result: Result<Manifest, ArchipelagoCurriculumError> = Result { () throws(ArchipelagoCurriculumError) in
            try Manifest(id: standard.id, seed: seed, shapes: standard.shapes, authored: standard.authored)
        }
        switch result {
        case .success(let manifest): return manifest
        case .failure: return nil
        }
    }

    // MARK: Helpers

    /// The id of catalog index `index`: "ha-" and index + 1 in three digits.
    static func levelID(_ index: Int) -> String {
        let number: String = String(index + 1)
        return "ha-" + String(repeating: "0", count: max(0, 3 - number.count)) + number
    }

    /// The witness stored in `entry`, as `HarmonicArchipelagoReplay.verify` and the compiler's `ideas` take it.
    static func witness(_ entry: Entry) -> ArchipelagoWitness {
        ArchipelagoWitness(target: entry.target, tunes: entry.tunes, fewestMoves: entry.fewestMoves,
                           solvingSettings: entry.solvingSettings, work: 0, contrast: entry.contrast,
                           certificate: nil)
    }

    /// The number of settings of `level` (the product over islands of modes · steps), saturating above 2²⁰.
    static func settingsCount(_ level: Level) -> Int {
        var product: Int = 1
        for island in level.islands {
            product *= island.modes.count * island.steps
            if product > 1 << 20 { return product }
        }
        return product
    }

    /// The setting after `setting` in odometer order (island 0 fastest, its step before its mode); wraps to zero.
    static func advance(_ setting: inout ArchipelagoSettings, in level: Level) {
        for island in 0..<level.islands.count {
            setting.steps[island] += 1
            if setting.steps[island] < level.islands[island].steps { return }
            setting.steps[island] = 0
            setting.modes[island] += 1
            if setting.modes[island] < level.islands[island].modes.count { return }
            setting.modes[island] = 0
        }
    }

    /// Every setting the public judge solves, in odometer order (T-R03G0403-012). A bridge's verdict reads only the
    /// settings of its two islands (`HarmonicArchipelagoField.samples`), so `bridgeHolds` is tabulated once per pair
    /// of local settings; every setting of the full product is then screened by the tables, and each survivor (every
    /// bridge holds) is judged in full, which adds the clearance and drift checks. Same result as judging all
    /// settings; cost O(bridges · local² + settings + survivors · judge).
    static func bruteForce(_ level: Level) -> [ArchipelagoSettings] {
        let count: Int = level.islands.count
        var locals: [Int] = []
        for island in level.islands { locals.append(island.modes.count * island.steps) }
        var tables: [[Bool]] = []
        for (index, bridge) in level.bridges.enumerated() {
            var table: [Bool] = []
            for a in 0..<locals[bridge.from] {
                for b in 0..<locals[bridge.to] {
                    var modes: [Int] = [Int](repeating: 0, count: count)
                    var steps: [Int] = [Int](repeating: 0, count: count)
                    modes[bridge.from] = a / level.islands[bridge.from].steps
                    steps[bridge.from] = a % level.islands[bridge.from].steps
                    modes[bridge.to] = b / level.islands[bridge.to].steps
                    steps[bridge.to] = b % level.islands[bridge.to].steps
                    let probe: ArchipelagoSettings = ArchipelagoSettings(modes: modes, steps: steps)
                    table.append(HarmonicArchipelagoField.bridgeHolds(level, bridge: index, settings: probe))
                }
            }
            tables.append(table)
        }
        let zeros: [Int] = [Int](repeating: 0, count: count)
        var setting: ArchipelagoSettings = ArchipelagoSettings(modes: zeros, steps: zeros)
        var found: [ArchipelagoSettings] = []
        for _ in 0..<settingsCount(level) {
            var screened: Bool = true
            for (index, bridge) in level.bridges.enumerated() {
                let a: Int = setting.modes[bridge.from] * level.islands[bridge.from].steps + setting.steps[bridge.from]
                let b: Int = setting.modes[bridge.to] * level.islands[bridge.to].steps + setting.steps[bridge.to]
                if !tables[index][a * locals[bridge.to] + b] {
                    screened = false
                    break
                }
            }
            if screened, HarmonicArchipelagoField.judge(level, settings: setting).isSolved { found.append(setting) }
            advance(&setting, in: level)
        }
        return found
    }

    /// The refusal `body` throws, or nil when it succeeds.
    static func refusal(_ body: () throws(ArchipelagoCurriculumError) -> Void) -> ArchipelagoCurriculumError? {
        let result: Result<Void, ArchipelagoCurriculumError> = Result { () throws(ArchipelagoCurriculumError) in
            try body()
        }
        switch result {
        case .success: return nil
        case .failure(let error): return error
        }
    }

    /// `shape` with another tuned range, tune range and attempt count.
    static func reshaped(_ shape: ArchipelagoBandShape, tuned: ClosedRange<Int>? = nil, tunes: ClosedRange<Int>? = nil,
                         attempts: Int? = nil) -> ArchipelagoBandShape {
        ArchipelagoBandShape(name: shape.name, islands: shape.islands, tuned: tuned ?? shape.tuned,
                             modeCount: shape.modeCount, stepCount: shape.stepCount,
                             stonesPerBridge: shape.stonesPerBridge, volumes: shape.volumes,
                             clearance: shape.clearance, overtones: shape.overtones, drift: shape.drift,
                             segments: shape.segments, tunes: tunes ?? shape.tunes, slack: shape.slack,
                             attempts: attempts ?? shape.attempts)
    }

    /// `recipe` with other parts (nil keeps the recipe's own).
    static func rebuilt(_ recipe: ArchipelagoRecipe, bridges: [ArchipelagoBridge]? = nil,
                        volumes: [ArchipelagoVolume]? = nil, clearance: Int? = nil,
                        target: ArchipelagoSettings? = nil, note: String?? = nil) -> ArchipelagoRecipe {
        ArchipelagoRecipe(islands: recipe.islands, bridges: bridges ?? recipe.bridges, stones: recipe.stones,
                          volumes: volumes ?? recipe.volumes, clearance: clearance ?? recipe.clearance,
                          drift: recipe.drift, target: target ?? recipe.target, slack: recipe.slack,
                          idea: recipe.idea, note: note ?? recipe.note)
    }

    /// The start settings of `recipe`'s islands.
    static func starts(_ recipe: ArchipelagoRecipe) -> ArchipelagoSettings {
        var modes: [Int] = []
        var steps: [Int] = []
        for island in recipe.islands {
            modes.append(island.startMode)
            steps.append(island.startStep)
        }
        return ArchipelagoSettings(modes: modes, steps: steps)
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
    static func firstDrawn(_ shape: ArchipelagoBandShape, seed: UInt64, index: Int) -> ArchipelagoRecipe? {
        let levelSeed: UInt64 = SeedDerivation.derive(seed, index: UInt64(index))
        for attempt in 0..<max(0, shape.attempts) {
            var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(levelSeed, index: UInt64(attempt)))
            if let recipe = Compiler.generate(shape, random: &random) { return recipe }
        }
        return nil
    }

    /// The idea an authored recipe must use: its own, or its band's idea for `practice`.
    static func taughtIdea(_ recipe: ArchipelagoRecipe, band: Int) -> ArchipelagoIdea? {
        recipe.idea == .practice ? bandIdeas[band] : recipe.idea
    }

    // MARK: Authored recipes (research D7)

    @Test(arguments: 0..<10) func authoredRecipePassesTheChecks(index: Int) throws {
        let recipe: ArchipelagoRecipe = Manifest.standard.authored[index]
        let band: Int = index / Manifest.authoredPerBand
        let catalogIndex: Int = band * Manifest.perBand + index % Manifest.authoredPerBand
        let level: Level = try Compiler.level(from: recipe, id: Self.levelID(catalogIndex), budget: 50)
        let accepted: Result<ArchipelagoWitness, CurriculumRejection> = Compiler.accept(
            level, target: recipe.target, tunes: 1...50, slack: recipe.slack)
        guard case .success(let witness) = accepted else {
            Issue.record("authored \(index) refused: \(accepted)")
            return
        }
        #expect(witness.solvingSettings == 1, "authored \(index)")
        #expect(witness.target == recipe.target, "authored \(index)")
        #expect(witness.tuneCount == Self.authoredTunes[index], "authored \(index)")
        #expect(witness.fewestMoves == Self.authoredMoves[index], "authored \(index)")
        var back: Int = 0
        for move in witness.tunes where move.by == -1 { back += 1 }
        #expect(back == Self.authoredBackTunes[index], "authored \(index) tunes \(witness.tunes)")
        #expect(witness.contrast != nil, "authored \(index)")
        let certificate: ProductRefutation = try #require(witness.certificate, "authored \(index)")
        #expect(try HarmonicArchipelagoReplay.verifyCertificate(level, certificate) == 1, "authored \(index)")
        if Self.settingsCount(level) <= Self.bruteForceCap {
            let solutions: [ArchipelagoSettings] = Self.bruteForce(level)
            let expected: [ArchipelagoSettings] = [recipe.target]
            #expect(solutions == expected, "authored \(index)")
        }
        let used: Set<ArchipelagoIdea> = Compiler.ideas(level, witness: witness)
        let taught: ArchipelagoIdea = try #require(Self.taughtIdea(recipe, band: band))
        #expect(used.contains(taught), "authored \(index) does not use \(taught): \(used)")
        for idea in used where idea != .practice {
            let introduced: Int = Self.introductions[idea] ?? Int.max
            #expect(introduced <= catalogIndex, "authored \(index) uses \(idea) before \(introduced)")
        }
    }

    /// The taught idea is what makes the answer unique: the storm level without its volume and both band-3 levels
    /// without their clearance have 2 solving settings each (research D7, measured with the model of the judge).
    @Test func taughtIdeaMakesTheAnswerUnique() throws {
        let authored: [ArchipelagoRecipe] = Manifest.standard.authored
        let noVolumes: [ArchipelagoVolume] = []
        var variants: [(index: Int, recipe: ArchipelagoRecipe)] = []
        variants.append((3, Self.rebuilt(authored[3], volumes: noVolumes)))
        variants.append((4, Self.rebuilt(authored[4], clearance: 0)))
        variants.append((5, Self.rebuilt(authored[5], clearance: 0)))
        for variant in variants {
            let level: Level = try Compiler.level(from: variant.recipe, id: "ha-key", budget: 50)
            let solutions: [ArchipelagoSettings] = Self.bruteForce(level)
            #expect(solutions.count == 2, "authored \(variant.index) without its idea: \(solutions)")
            #expect(solutions.contains(variant.recipe.target), "authored \(variant.index)")
        }
    }

    // MARK: Catalog (SC-001, SC-003)

    @Test func catalogShapeAndIDs() throws {
        let catalog: Curriculum = try Self.catalog()
        #expect(catalog.id == "harmonic-archipelago")
        #expect(catalog.id == Manifest.standard.id)
        #expect(catalog.seed == Manifest.standard.seed)
        #expect(catalog.entries.count == Manifest.bandCount * Manifest.perBand)
        for i in 0..<catalog.entries.count {
            let entry: Entry = catalog.entries[i]
            #expect(entry.index == i)
            #expect(entry.band == i / Manifest.perBand)
            #expect(entry.level.id == Self.levelID(i))
            #expect(entry.tuneCount == entry.tunes.count, "\(entry.level.id)")
            #expect(entry.tuneCount >= 1, "\(entry.level.id)")
            #expect(entry.tuneCount <= entry.level.budget, "\(entry.level.id)")
            #expect(entry.solvingSettings == 1, "\(entry.level.id)")
            #expect(Self.settingsCount(entry.level) <= Manifest.maxSettings, "\(entry.level.id)")
        }
        #expect(Self.levelID(0) == "ha-001")
        #expect(Self.levelID(99) == "ha-100")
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

        let result: ArchipelagoSolverResult = try HarmonicArchipelagoSolver.solve(level, budget: Compiler.workBudget)
        guard case .solved(let solved) = result else {
            Issue.record("\(id) does not solve: \(result)")
            return
        }
        #expect(solved.solvingSettings == 1, "\(id)")
        #expect(solved.target == entry.target, "\(id)")
        #expect(solved.tunes == entry.tunes, "\(id)")
        #expect(solved.fewestMoves == entry.fewestMoves, "\(id)")
        #expect(solved.contrast == entry.contrast, "\(id)")
        let certificate: ProductRefutation = try #require(solved.certificate, "\(id) has no certificate")
        #expect(try HarmonicArchipelagoReplay.verifyCertificate(level, certificate) == 1, "\(id)")

        #expect(HarmonicArchipelagoReplay.verify(level, witness: Self.witness(entry)), "\(id)")
        var play: HarmonicArchipelagoPlay = HarmonicArchipelagoPlay(level: level)
        for action in HarmonicArchipelagoReplay.tuneActions(for: Self.witness(entry)) {
            if case .failure(let refused) = play.apply(action) { Issue.record("\(id): \(action) refused \(refused)") }
        }
        #expect(play.state.status == .solved, "\(id)")
        #expect(play.state.movesSpent <= level.budget, "\(id)")

        let contrast: ArchipelagoContrast = try #require(entry.contrast, "\(id) has no contrast")
        let puzzle: HarmonicArchipelagoPuzzle = HarmonicArchipelagoPuzzle(level: level)
        let moved: ArchipelagoSettings = try #require(puzzle.apply(contrast.move, to: entry.target), "\(id)")
        let judgement: ArchipelagoJudgement = HarmonicArchipelagoField.judge(level, settings: moved)
        #expect(!judgement.isSolved, "\(id)")
        #expect(judgement.reason == contrast.reason, "\(id)")
    }

    /// Spec SC-002: bands 1–4 (catalog indices 0 … 79, at most 4,096 settings each).
    @Test(arguments: 0..<80) func bruteForceAndCertify(index: Int) throws {
        let catalog: Curriculum = try Self.catalog()
        try #require(index < catalog.entries.count)
        let entry: Entry = catalog.entries[index]
        let level: Level = entry.level
        let count: Int = Self.settingsCount(level)
        #expect(count <= Self.bruteForceCap, "\(level.id) has \(count) settings")
        #expect(HarmonicArchipelagoField.settingsCount(level) == count, "\(level.id)")
        guard count <= Self.bruteForceCap else { return }

        let solutions: [ArchipelagoSettings] = Self.bruteForce(level)
        let expected: [ArchipelagoSettings] = [entry.target]
        #expect(solutions == expected, "\(level.id): solving settings \(solutions)")

        let puzzle: HarmonicArchipelagoPuzzle = HarmonicArchipelagoPuzzle(level: level)
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: entry.tuneCount)
        let screened: ScreenedArchipelagoRules = ScreenedArchipelagoRules(puzzle: puzzle, solved: Set(solutions))
        let puzzleLevel: PuzzleLevel<ScreenedArchipelagoRules> = try PuzzleLevel<ScreenedArchipelagoRules>(
            rulesID: screened.rulesID, start: puzzle.start, solution: entry.tunes, uniqueness: .goal, budget: budget)
        let certificate: PuzzleCertificate = PuzzleValidator.certify(puzzleLevel, rules: screened)
        #expect(certificate.verdict == .valid, "\(level.id)")
        #expect(certificate.shortest == entry.tuneCount, "\(level.id)")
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
            var modes: [String] = []
            for value in entry.target.modes { modes.append(String(value)) }
            var steps: [String] = []
            for value in entry.target.steps { steps.append(String(value)) }
            text += "\(entry.level.fingerprint) \(entry.tuneCount) "
            text += modes.joined(separator: ",") + "|" + steps.joined(separator: ",") + "\n"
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
            let shape: ArchipelagoBandShape = standard.shapes[band]
            let first: ArchipelagoRecipe? = Self.firstDrawn(shape, seed: standard.seed, index: index)
            let second: ArchipelagoRecipe? = Self.firstDrawn(shape, seed: other.seed, index: index)
            #expect(first != nil && second != nil, "band \(band)")
            #expect(first != second, "band \(band): another seed draws the same first recipe")
            for position in 0..<Manifest.authoredPerBand {
                let entry: Entry = catalog.entries[band * Manifest.perBand + position]
                let recipe: ArchipelagoRecipe = other.authored[band * Manifest.authoredPerBand + position]
                let rebuilt: Level = try Compiler.level(from: recipe, id: entry.level.id, budget: entry.level.budget)
                #expect(rebuilt == entry.level, "\(entry.level.id)")
            }
        }
    }

    // MARK: Teaching (SC-005)

    @Test func authoredLevelsOpenEachBand() throws {
        let catalog: Curriculum = try Self.catalog()
        let authored: [ArchipelagoRecipe] = Manifest.standard.authored
        for band in 0..<Manifest.bandCount {
            for position in 0..<Manifest.perBand {
                let entry: Entry = catalog.entries[band * Manifest.perBand + position]
                guard position < Manifest.authoredPerBand else {
                    #expect(entry.idea == nil && entry.note == nil, "\(entry.level.id)")
                    continue
                }
                let recipe: ArchipelagoRecipe = authored[band * Manifest.authoredPerBand + position]
                #expect(entry.idea != nil && entry.idea == recipe.idea, "\(entry.level.id)")
                #expect(entry.note != nil && entry.note == recipe.note, "\(entry.level.id)")
                #expect((entry.note ?? "").count <= Manifest.maxNoteLength, "\(entry.level.id)")
                let rebuilt: Level = try Compiler.level(from: recipe, id: entry.level.id, budget: entry.level.budget)
                #expect(rebuilt == entry.level, "\(entry.level.id)")
                #expect(entry.target == recipe.target, "\(entry.level.id)")
                #expect(entry.level.budget == min(50, entry.tuneCount + recipe.slack), "\(entry.level.id)")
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
            let used: Set<ArchipelagoIdea> = Compiler.ideas(entry.level, witness: Self.witness(entry))
            #expect(used.contains(.oneBridge), "\(entry.level.id)")
            for idea in used where idea != .practice {
                let introduced: Int = Self.introductions[idea] ?? Int.max
                #expect(introduced <= entry.index, "\(entry.level.id) uses \(idea) before \(introduced)")
            }
            if let idea = entry.idea {
                let taught: ArchipelagoIdea = idea == .practice ? Self.bandIdeas[entry.band] : idea
                #expect(used.contains(taught), "\(entry.level.id) does not use \(taught)")
            }
        }
    }

    // MARK: Progression (SC-006)

    @Test func tunesRiseWithinAndAcrossBands() throws {
        let catalog: Curriculum = try Self.catalog()
        var medians: [Double] = []
        for band in 0..<Manifest.bandCount {
            var tunes: [Int] = []
            for position in Manifest.authoredPerBand..<Manifest.perBand {
                tunes.append(catalog.entries[band * Manifest.perBand + position].tuneCount)
            }
            for i in 1..<tunes.count {
                #expect(tunes[i - 1] <= tunes[i], "band \(band) tunes \(tunes)")
            }
            let shape: ArchipelagoBandShape = Manifest.standard.shapes[band]
            for value in tunes { #expect(shape.tunes.contains(value), "band \(band) tunes \(value)") }
            medians.append(Self.median(tunes))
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
        var shapes4: [ArchipelagoBandShape] = standard.shapes
        shapes4.removeLast()
        var authored9: [ArchipelagoRecipe] = standard.authored
        authored9.removeLast()
        var longNote: [ArchipelagoRecipe] = standard.authored
        let tooLong: String? = String(repeating: "n", count: 81)
        longNote[0] = Self.rebuilt(longNote[0], note: tooLong)
        var noAttempts: [ArchipelagoBandShape] = standard.shapes
        noAttempts[0] = Self.reshaped(noAttempts[0], attempts: 0)
        var longTunes: [ArchipelagoBandShape] = standard.shapes
        longTunes[1] = Self.reshaped(longTunes[1], tunes: 3...31)
        var manySettings: [ArchipelagoBandShape] = standard.shapes
        manySettings[3] = Self.reshaped(manySettings[3], tuned: 3...5)
        var startSolves: [ArchipelagoRecipe] = standard.authored
        startSolves[2] = Self.rebuilt(startSolves[2], target: Self.starts(startSolves[2]))
        var badTarget: [ArchipelagoRecipe] = standard.authored
        badTarget[0] = Self.rebuilt(badTarget[0], target: ArchipelagoSettings(modes: [3, 0], steps: [2, 0]))
        var badBridge: [ArchipelagoRecipe] = standard.authored
        let strayBridges: [ArchipelagoBridge] = [ArchipelagoBridge(from: 0, to: 5, segments: 16)]
        badBridge[0] = Self.rebuilt(badBridge[0], bridges: strayBridges)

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

        var cases: [(ArchipelagoCurriculumError?, ArchipelagoCurriculumError)] = []
        cases.append((Self.refusal { () throws(ArchipelagoCurriculumError) in
            _ = try Manifest(id: "Harmonic_Archipelago", seed: 1, shapes: standard.shapes, authored: standard.authored)
        }, .manifest("id")))
        cases.append((Self.refusal { () throws(ArchipelagoCurriculumError) in
            _ = try Manifest(id: "harmonic-archipelago", seed: 1, shapes: shapes4, authored: standard.authored)
        }, .manifest("shapes")))
        cases.append((Self.refusal { () throws(ArchipelagoCurriculumError) in
            _ = try Manifest(id: "harmonic-archipelago", seed: 1, shapes: standard.shapes, authored: authored9)
        }, .manifest("authored")))
        cases.append((Self.refusal { () throws(ArchipelagoCurriculumError) in
            _ = try Manifest(id: "harmonic-archipelago", seed: 1, shapes: standard.shapes, authored: longNote)
        }, .recipe(index: 0, reason: "note")))
        cases.append((Self.refusal { () throws(ArchipelagoCurriculumError) in
            _ = try Manifest(id: "harmonic-archipelago", seed: 1, shapes: noAttempts, authored: standard.authored)
        }, .shape(band: 0, reason: "attempts")))
        cases.append((Self.refusal { () throws(ArchipelagoCurriculumError) in
            _ = try Manifest(id: "harmonic-archipelago", seed: 1, shapes: longTunes, authored: standard.authored)
        }, .shape(band: 1, reason: "tunes")))
        cases.append((Self.refusal { () throws(ArchipelagoCurriculumError) in
            _ = try Manifest(id: "harmonic-archipelago", seed: 1, shapes: manySettings, authored: standard.authored)
        }, .shape(band: 3, reason: "settings")))
        cases.append((Self.refusal { () throws(ArchipelagoCurriculumError) in
            _ = try Manifest(id: "harmonic-archipelago", seed: 1, shapes: standard.shapes, authored: startSolves)
        }, .recipe(index: 2, reason: "start")))
        cases.append((Self.refusal { () throws(ArchipelagoCurriculumError) in
            _ = try Manifest(id: "harmonic-archipelago", seed: 1, shapes: standard.shapes, authored: badTarget)
        }, .recipe(index: 0, reason: "target")))
        cases.append((Self.refusal { () throws(ArchipelagoCurriculumError) in
            _ = try Manifest(id: "harmonic-archipelago", seed: 1, shapes: standard.shapes, authored: badBridge)
        }, .recipe(index: 0, reason: "bridge.island")))
        cases.append((Self.refusal { () throws(ArchipelagoCurriculumError) in _ = try Curriculum.decode(schemaTwo) },
                      .schema(2)))
        cases.append((Self.refusal { () throws(ArchipelagoCurriculumError) in _ = try Curriculum.decode(tampered) },
                      .digest))
        cases.append((Self.refusal { () throws(ArchipelagoCurriculumError) in _ = try Curriculum.decode(shortSeed) },
                      .resource))
        cases.append((Self.refusal { () throws(ArchipelagoCurriculumError) in _ = try Curriculum.decode(upperSeed) },
                      .resource))
        cases.append((Self.refusal { () throws(ArchipelagoCurriculumError) in _ = try Curriculum.decode(malformed) },
                      .resource))
        cases.append((Self.refusal { () throws(ArchipelagoCurriculumError) in
            _ = try Curriculum.decode(placeholder)
        }, .resource))

        #expect(cases.count >= 6)
        for (found, expected) in cases {
            #expect(found == expected)
            #expect(found?.reasonCode == "r3-g04.curriculum")
        }
        let accepted: ArchipelagoCurriculumError? = Self.refusal { () throws(ArchipelagoCurriculumError) in
            _ = try Curriculum.decode(empty.encoded())
        }
        #expect(accepted == nil)
    }

    @Test func reasonTextsRoundTrip() {
        var reasons: [ArchipelagoReason] = []
        reasons.append(.missedStone(bridge: 2, stone: 1))
        reasons.append(.touchedVolume(bridge: 0, volume: 3))
        reasons.append(.crossing(first: 1, second: 4))
        for reason in reasons {
            let text: String = HarmonicArchipelagoField.reasonText(reason)
            #expect(Curriculum.reason(text: text) == reason, "\(text)")
        }
        let bad: [String] = ["", "-", "stone.1", "stone.1.2.3", "storm.1.2", "stone.a.1", "stone.01.2", "volume..1"]
        for text in bad { #expect(Curriculum.reason(text: text) == nil, "\(text)") }
    }

    /// An authored recipe that passes the manifest but not the compiler's checks refuses the whole band: the band-2
    /// storm level without its volume has 2 solving settings (research D7).
    @Test func failingAuthoredRecipeRefusesTheBand() throws {
        let standard: Manifest = Manifest.standard
        var authored: [ArchipelagoRecipe] = standard.authored
        let noVolumes: [ArchipelagoVolume] = []
        authored[3] = Self.rebuilt(authored[3], volumes: noVolumes)
        let manifest: Manifest = try Manifest(id: standard.id, seed: standard.seed, shapes: standard.shapes,
                                              authored: authored)
        let found: ArchipelagoCurriculumError? = Self.refusal { () throws(ArchipelagoCurriculumError) in
            _ = try Compiler.compileBand(manifest, band: 1)
        }
        #expect(found == .recipe(index: 3, reason: "ambiguous"))
        #expect(found?.reasonCode == "r3-g04.curriculum")
    }

    @Test func oneAttemptBandIsExhausted() throws {
        let standard: Manifest = Manifest.standard
        var shapes: [ArchipelagoBandShape] = standard.shapes
        // One tuned island of 3 modes and 4 steps is at most 3 tunes from any target, so 25 … 30 cannot be accepted.
        shapes[0] = Self.reshaped(shapes[0], tunes: 25...30, attempts: 1)
        let manifest: Manifest = try Manifest(id: standard.id, seed: standard.seed, shapes: shapes,
                                              authored: standard.authored)
        let found: ArchipelagoCurriculumError? = Self.refusal { () throws(ArchipelagoCurriculumError) in
            _ = try Compiler.compileBand(manifest, band: 0)
        }
        #expect(found?.reasonCode == "r3-g04.curriculum")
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
        let shapes: [ArchipelagoBandShape] = [ArchipelagoBandShape](repeating: standard.shapes[0],
                                                                    count: standard.shapes.count)
        var authored: [ArchipelagoRecipe] = standard.authored
        authored[Manifest.authoredPerBand] = authored[0]
        let manifest: Manifest = try Manifest(id: standard.id, seed: standard.seed, shapes: shapes,
                                              authored: authored)
        let found: ArchipelagoCurriculumError? = Self.refusal { () throws(ArchipelagoCurriculumError) in
            _ = try Compiler.compile(manifest)
        }
        #expect(found?.reasonCode == "r3-g04.curriculum")
        let expected: ArchipelagoCurriculumError = .exhausted(band: 1, level: Manifest.perBand,
                                                              rejections: ["duplicate": 1])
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
            let decoded: Result<Curriculum, ArchipelagoCurriculumError> = Result {
                () throws(ArchipelagoCurriculumError) in
                try Curriculum.decode(catalog.encoded())
            }
            #expect((try? decoded.get()) == catalog)
        }
    }

    @Test func standardManifestShape() {
        let standard: Manifest = Manifest.standard
        #expect(standard.id == "harmonic-archipelago")
        #expect(standard.seed == 0x4841_524D_4152_4348)
        #expect(standard.shapes.count == 5)
        #expect(standard.authored.count == 10)
        var names: [String] = []
        for shape in standard.shapes { names.append(shape.name) }
        let expectedNames: [String] = ["one-bridge", "shared-island", "clearance", "overtone", "drift"]
        #expect(names == expectedNames)
        // Spec clarification 2: islands, tuned (modes, steps), stones, volumes, clearance, overtones, drift, tunes,
        // slack; 16 segments in bands 1–4 and 8 in band 5 (the probe of T-R03G0403-002).
        let islands: [Int] = [2, 3, 4, 5, 6]
        let tuned: [ClosedRange<Int>] = [1...1, 2...2, 2...3, 3...3, 4...4]
        let modeCounts: [Int] = [3, 3, 3, 4, 3]
        let volumes: [ClosedRange<Int>] = [0...0, 1...2, 1...3, 2...4, 2...4]
        let clearance: [Bool] = [false, false, true, true, true]
        let overtones: [ClosedRange<Int>] = [0...0, 0...0, 0...0, 1...2, 1...2]
        let drift: [ClosedRange<Int>] = [0...0, 0...0, 0...0, 0...0, 8...32]
        let segments: [Int] = [16, 16, 16, 16, 8]
        let tunes: [ClosedRange<Int>] = [1...3, 2...5, 3...7, 4...9, 5...11]
        let slack: [Int] = [4, 3, 3, 2, 2]
        let settings: [Int] = [12, 144, 1_728, 4_096, 20_736]
        for band in 0..<standard.shapes.count {
            let shape: ArchipelagoBandShape = standard.shapes[band]
            #expect(shape.islands == islands[band], "band \(band)")
            #expect(shape.tuned == tuned[band], "band \(band)")
            #expect(shape.modeCount == modeCounts[band], "band \(band)")
            #expect(shape.stepCount == 4, "band \(band)")
            #expect(shape.stonesPerBridge == 2...3, "band \(band)")
            #expect(shape.volumes == volumes[band], "band \(band)")
            #expect(shape.clearance == clearance[band], "band \(band)")
            #expect(shape.overtones == overtones[band], "band \(band)")
            #expect(shape.drift == drift[band], "band \(band)")
            #expect(shape.segments == segments[band], "band \(band)")
            #expect(shape.tunes == tunes[band], "band \(band)")
            #expect(shape.slack == slack[band], "band \(band)")
            #expect((1...10_000).contains(shape.attempts), "band \(band)")
            var largest: Int = 1
            for _ in 0..<shape.tuned.upperBound { largest *= shape.modeCount * shape.stepCount }
            #expect(largest == settings[band], "band \(band)")
            #expect(largest <= Manifest.maxSettings, "band \(band)")
        }
        var ideas: [ArchipelagoIdea?] = []
        for recipe in standard.authored { ideas.append(recipe.idea) }
        let expected: [ArchipelagoIdea?] = [.oneBridge, .tuneBack, .sharedIsland, .storm, .clearance, .practice,
                                            .overtone, .practice, .drift, .practice]
        #expect(ideas == expected)
        for index in 0..<standard.authored.count {
            let recipe: ArchipelagoRecipe = standard.authored[index]
            let note: String = recipe.note ?? ""
            #expect(!note.isEmpty && note.count <= Manifest.maxNoteLength, "\(note)")
            let band: Int = index / Manifest.authoredPerBand
            for bridge in recipe.bridges {
                #expect(bridge.segments == segments[band], "authored \(index)")
            }
            #expect(recipe.islands.count == islands[band], "authored \(index)")
        }
    }
}

/// Harmonic Archipelago's puzzle rules with the goal test answered from the brute force's solved set
/// (T-R03G0403-012): moves and `apply` are the puzzle's own, and `isSolved` is membership in the settings the public
/// judge solves over the whole space, so `PuzzleValidator.certify` sees the same predicate as with the puzzle (whose
/// `isSolved` is that judgement on valid settings, the only ones `apply` returns) without judging each state again.
struct ScreenedArchipelagoRules: PuzzleRules {
    /// The level's puzzle.
    let puzzle: HarmonicArchipelagoPuzzle
    /// Every setting the public judge solves.
    let solved: Set<ArchipelagoSettings>

    var rulesID: String { puzzle.rulesID }

    func moves(in state: ArchipelagoSettings) -> [HarmonicArchipelagoPuzzle.Move] { puzzle.moves(in: state) }

    func apply(_ move: HarmonicArchipelagoPuzzle.Move, to state: ArchipelagoSettings) -> ArchipelagoSettings? {
        puzzle.apply(move, to: state)
    }

    func isSolved(_ state: ArchipelagoSettings) -> Bool { solved.contains(state) }
}
