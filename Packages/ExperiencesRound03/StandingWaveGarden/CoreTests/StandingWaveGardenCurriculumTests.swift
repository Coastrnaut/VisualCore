// StandingWaveGardenCurriculumTests — feature R03-G10-03 T-R03G1003-011, 014, 018, 020, 022 (agent D)
// (FR-R03G1003-001 … 012; SC-R03G1003-001 … 007; clarifications 2 and 4; research D5 … D7, D9 … D11;
// contracts/curriculum.md). Each band of the standard manifest is compiled once per process (a shared static per band,
// `Compiler.compileDetailed`; `PROBE curriculum-compile-seconds <s> band <b>`, no time assertion; band 5 never twice)
// and the fresh catalog is checked: 100 entries, 20 per band in band order, ids swg-001 … swg-100, world index / 10 + 1
// and tier = world; per level the solver finds the stored witness with exactly one solving setting in the whole space
// and a certificate that `StandingWaveGardenReplay.verifyCertificate` re-checks to 1, the witness verifies with
// `StandingWaveGardenReplay.verify`, its actions (`StandingWaveGardenReplay.actions(for:)`: the steps, then a commit)
// played through `StandingWaveGardenPlay` leave it solved at the target with moveCount = moves.count ≤ budget =
// moveCount + slack ≤ 60, and the contrast breaks the garden with the stored judgement; a brute force with
// `StandingWaveGardenField.physicalJudge` finds exactly the target and `PuzzleValidator.certify` with
// `StandingWaveGardenPuzzle` (uniqueness `.goal`) is valid with shortest == moveCount on every level (at most 4,096
// settings by the band table); 0 duplicate fingerprints and geometry keys; a thorn-reordered twin and, where `mirror`
// exists, the exact mirror twin of a catalog level share its geometry key and are refused `duplicate` by the seen
// check. The 10 authored recipes pass the compiler's acceptance on their own and use their idea and no later one; the
// first 2 entries of each band are the authored recipes in order with idea and note; `practice` is never used; the
// generated moves never decrease within a band and the band medians of the 18 generated levels rise strictly;
// palettes and variety values equal `LevelVarietyPlanner.planCurriculum` of the compiler's variety specification for
// the standard seed.
//
// The stored resource (`StandingWaveGardenCurriculum.load()`, decoded once per process): its digest equals a pinned
// constant ("RECORD" until the writing run and two host runs agree; the test prints `PROBE curriculum-digest <value>`);
// each stored band encodes byte for byte equal to the fresh band; the stored rejection totals equal the sum of the
// fresh bands'; the file is the canonical encoding (sorted keys, final LF) of what it decodes to. With
// `VC_WRITE_CURRICULUM=<path>` the full catalog is compiled (`Compiler.compile`, the only compilation in that run) and
// written there instead, and every test that needs a fresh band returns at once. Another seed changes band 1's first
// drawn recipe and none of its authored levels; seeds 0 and UInt64.max are accepted. Refusals carry
// "r3-g10.curriculum": manifest, shape and recipe refusals in the check order, a band with 1 attempt and an
// unreachable move range fails with `.exhausted` and no partial catalog, stored-form refusals (schema 2, tampered
// digest, noncanonical or refused level, bad row, bad reason text, wrong world, tier or move count). Explicit types,
// plain loops (no nested literals), typed throws through `Result`; no `catch let … as`; no wall-clock assertion.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import StandingWaveGardenCore

@Suite struct StandingWaveGardenCurriculumTests {
    typealias Curriculum = StandingWaveGardenCurriculum
    typealias Manifest = GardenCurriculumManifest
    typealias Compiler = StandingWaveGardenCompiler
    typealias Level = StandingWaveGardenLevel
    typealias Entry = GardenCurriculumEntry
    typealias Puzzle = StandingWaveGardenPuzzle
    typealias Replay = StandingWaveGardenReplay
    typealias Field = StandingWaveGardenField
    typealias Play = StandingWaveGardenPlay
    typealias Wall = StandingWaveGardenLevel.Wall
    typealias Bed = StandingWaveGardenLevel.Bed
    typealias Seed = StandingWaveGardenLevel.Seed
    typealias Thorn = StandingWaveGardenLevel.Thorn

    /// The pinned catalog digest ("RECORD" until the writing run and two host runs agree, T-R03G1003-027).
    static let pinnedDigest: String = "1f954616c5667de765ec9e6b0573be93b16ce2d7c859553aaf1d6a2fa98d0b5b"
    /// The 0-based band in which each idea is introduced (contracts/curriculum.md "Idea use").
    static let introductionBand: [GardenIdea: Int] = [
        .wallDial: 0, .modeDial: 0, .thorn: 1, .trough: 1, .restingSeed: 2, .twoWalls: 2, .bedChange: 3,
        .twoModes: 3, .fourWalls: 4,
    ]
    /// The authored ideas in written order (research D9).
    static let authoredIdeas: [GardenIdea] = [
        .wallDial, .modeDial, .thorn, .trough, .restingSeed, .twoWalls, .bedChange, .twoModes, .fourWalls, .practice,
    ]
    /// The candidate texts of the standard seed (research D5), in trial order.
    static let seedTexts: [String] = [
        "SWGARDN1", "SWGARDN2", "SWGARDN3", "SWGARDN4", "SWGARDN5", "SWGARDN6", "SWGARDN7", "SWGARDN8", "SWGARDN9",
    ]
    /// The largest setting count checked by the brute force and `PuzzleValidator.certify` (every level by the band
    /// table: at most 3,072).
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
    static let loaded: Result<Curriculum, GardenCurriculumError> = Result { () throws(GardenCurriculumError) in
        try Curriculum.load()
    }

    /// A band's fresh entries and rejection counts.
    typealias BandPart = (entries: [Entry], rejections: [String: Int])

    /// Band 0 of the standard manifest, compiled once per process.
    static let band0: Result<BandPart, GardenCurriculumError> = timedBand(0)
    /// Band 1 of the standard manifest, compiled once per process.
    static let band1: Result<BandPart, GardenCurriculumError> = timedBand(1)
    /// Band 2 of the standard manifest, compiled once per process.
    static let band2: Result<BandPart, GardenCurriculumError> = timedBand(2)
    /// Band 3 of the standard manifest, compiled once per process.
    static let band3: Result<BandPart, GardenCurriculumError> = timedBand(3)
    /// Band 4 of the standard manifest, compiled once per process.
    static let band4: Result<BandPart, GardenCurriculumError> = timedBand(4)

    /// The shared compilation of `band` (entries and rejection counts).
    static func freshPart(_ band: Int) -> Result<BandPart, GardenCurriculumError> {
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
    static func timedBand(_ band: Int) -> Result<BandPart, GardenCurriculumError> {
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let result: Result<BandPart, GardenCurriculumError> = Result { () throws(GardenCurriculumError) in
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

    /// Whether this run compiles the bands (false in a `VC_WRITE_CURRICULUM` run, which compiles only once).
    static var compilesBands: Bool { writePath == nil }

    /// Entry `index` of the fresh catalog (only its band is compiled).
    static func freshEntry(_ index: Int) throws -> Entry {
        let band: Int = index / Manifest.perBand
        let entries: [Entry] = try freshPart(band).get().entries
        let position: Int = index - bandStart(band)
        try #require(position >= 0 && position < entries.count, "band \(band) has \(entries.count) entries")
        return entries[position]
    }

    /// The fresh catalog: the five shared bands in order, rejections summed (the cross-band duplicate check of
    /// `compile` is proven by `noDuplicateFingerprintsOrGeometry`).
    static func freshCatalog() throws -> Curriculum {
        var entries: [Entry] = []
        var rejections: [String: Int] = [:]
        for band in 0..<Manifest.bandCount {
            let part: BandPart = try freshPart(band).get()
            entries.append(contentsOf: part.entries)
            for (key, value) in part.rejections { rejections[key, default: 0] += value }
        }
        return Curriculum(id: Manifest.standard.id, seed: Manifest.standard.seed, entries: entries,
                          rejections: rejections)
    }

    /// The stored catalog, or its load error.
    static func catalog() throws -> Curriculum {
        try loaded.get()
    }

    /// The standard manifest with another seed (same shapes and authored recipes), or nil when refused.
    static func reseeded(_ seed: UInt64) -> Manifest? {
        let standard: Manifest = Manifest.standard
        let result: Result<Manifest, GardenCurriculumError> = Result { () throws(GardenCurriculumError) in
            try Manifest(id: standard.id, seed: seed, shapes: standard.shapes, authored: standard.authored)
        }
        switch result {
        case .success(let manifest): return manifest
        case .failure: return nil
        }
    }

    // MARK: Helpers

    /// The id of catalog index `index`: "swg-" and index + 1 in three digits.
    static func levelID(_ index: Int) -> String {
        CurriculumText.levelID(prefix: "swg", index: index)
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

    /// The witness stored in `entry`, as `StandingWaveGardenReplay.verify` takes it.
    static func witness(_ entry: Entry) -> GardenWitness {
        GardenWitness(target: entry.target, moves: entry.moves, changedVariables: entry.changedVariables,
                      solutionCount: entry.solutionCount, work: entry.work, contrast: entry.contrast,
                      certificate: nil, contradictsFlag: false)
    }

    /// The largest step count between two boards of `level`: |allowed| − 1 per adjustable wall plus
    /// ⌊|allowed| / 2⌋ per adjustable mode (a ring).
    static func largestDistance(_ level: Level) -> Int {
        var total: Int = 0
        for dial in Field.variables(level) {
            let size: Int = Field.domain(level, dial).count
            switch dial {
            case .wall: total += size - 1
            case .mode: total += size / 2
            }
        }
        return total
    }

    /// Every setting the public physical judgement solves, over all domain values of the variables in odometer order
    /// (last variable fastest), fixed dials at their start. Cost: one judgement per setting; call only below
    /// ``bruteForceCap``.
    static func bruteForce(_ level: Level) -> [GardenSetting] {
        let variables: [GardenDial] = Field.variables(level)
        var sizes: [Int] = []
        for variable in variables { sizes.append(Field.domain(level, variable).count) }
        var values: [Int] = [Int](repeating: 0, count: variables.count)
        var found: [GardenSetting] = []
        for _ in 0..<level.settingCount {
            if let setting = Field.setting(level, values: values), Field.physicalJudge(level, setting) == .solved {
                found.append(setting)
            }
            var position: Int = variables.count - 1
            while position >= 0 {
                values[position] += 1
                if values[position] < sizes[position] { break }
                values[position] = 0
                position -= 1
            }
        }
        return found
    }

    /// The refusal `body` throws, or nil when it succeeds.
    static func refusal(_ body: () throws(GardenCurriculumError) -> Void) -> GardenCurriculumError? {
        let result: Result<Void, GardenCurriculumError> = Result { () throws(GardenCurriculumError) in
            try body()
        }
        switch result {
        case .success: return nil
        case .failure(let error): return error
        }
    }

    /// The manifest of seed 1 with `shapes`, `authored` and `id`, or its refusal.
    static func refusal(shapes: [GardenBandShape], authored: [GardenRecipe],
                        id: String = "standing-wave-garden") -> GardenCurriculumError? {
        refusal { () throws(GardenCurriculumError) in
            _ = try Manifest(id: id, seed: 1, shapes: shapes, authored: authored)
        }
    }

    /// `shape` with other values (nil keeps the shape's own).
    static func reshaped(_ shape: GardenBandShape, name: String? = nil, walls: ClosedRange<Int>? = nil,
                         widths: ClosedRange<Int>? = nil, dials: ClosedRange<Int>? = nil, wallDials: Int? = nil,
                         modeDials: Int? = nil, wallList: ClosedRange<Int>? = nil, modeList: ClosedRange<Int>? = nil,
                         maxAmplitude: Int? = nil, seeds: ClosedRange<Int>? = nil, thorns: ClosedRange<Int>? = nil,
                         halfWidth: ClosedRange<Int>? = nil, ideas: Set<GardenIdea>? = nil,
                         moves: ClosedRange<Int>? = nil, slack: Int? = nil, attempts: Int? = nil) -> GardenBandShape {
        GardenBandShape(name: name ?? shape.name, walls: walls ?? shape.walls, widths: widths ?? shape.widths,
                        dials: dials ?? shape.dials, wallDials: wallDials ?? shape.wallDials,
                        modeDials: modeDials ?? shape.modeDials, wallList: wallList ?? shape.wallList,
                        modeList: modeList ?? shape.modeList, maxAmplitude: maxAmplitude ?? shape.maxAmplitude,
                        seeds: seeds ?? shape.seeds, thorns: thorns ?? shape.thorns,
                        halfWidth: halfWidth ?? shape.halfWidth, ideas: ideas ?? shape.ideas,
                        moves: moves ?? shape.moves, slack: slack ?? shape.slack, attempts: attempts ?? shape.attempts)
    }

    /// `recipe` with other parts (nil keeps the recipe's own).
    static func rebuilt(_ recipe: GardenRecipe, width: Int? = nil, walls: [Wall]? = nil, beds: [Bed]? = nil,
                        seeds: [Seed]? = nil, thorns: [Thorn]? = nil, target: GardenSetting? = nil,
                        slack: Int? = nil, idea: GardenIdea?? = nil, note: String?? = nil) -> GardenRecipe {
        GardenRecipe(width: width ?? recipe.width, walls: walls ?? recipe.walls, beds: beds ?? recipe.beds,
                     seeds: seeds ?? recipe.seeds, thorns: thorns ?? recipe.thorns, target: target ?? recipe.target,
                     slack: slack ?? recipe.slack, idea: idea ?? recipe.idea, note: note ?? recipe.note)
    }

    /// The recipe of `level` and `target` with `slack`, no idea and no note.
    static func recipe(of level: Level, target: GardenSetting, slack: Int) -> GardenRecipe {
        GardenRecipe(width: level.width, walls: level.walls, beds: level.beds, seeds: level.seeds,
                     thorns: level.thorns, target: target, slack: slack, idea: nil, note: nil)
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
    static func firstDrawn(_ shape: GardenBandShape, seed: UInt64, index: Int) -> GardenRecipe? {
        let levelSeed: UInt64 = SeedDerivation.derive(seed, index: UInt64(index))
        for attempt in 0..<max(0, shape.attempts) {
            var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(levelSeed, index: UInt64(attempt)))
            if let recipe = Compiler.generate(shape, random: &random) { return recipe }
        }
        return nil
    }

    /// The mirror image of `target` in a garden of `width`: wall X → width − X with the wall order reversed, the
    /// modes reversed (research D6).
    static func mirrored(_ target: GardenSetting, width: Int) -> GardenSetting {
        var walls: [Int] = []
        for position in target.walls.reversed() { walls.append(width - position) }
        return GardenSetting(walls: walls, modes: Array(target.modes.reversed()))
    }

    /// Whether `twin` passes the authored check with nothing seen and is refused `duplicate` once `key` is seen.
    static func expectRefusedTwin(_ twin: GardenRecipe, key: String, band: Int, label: String) {
        var fresh: Set<String> = []
        let accepted: GardenCurriculumError? = refusal { () throws(GardenCurriculumError) in
            _ = try Compiler.checkAuthored(twin, index: 0, band: band, seen: &fresh)
        }
        #expect(accepted == nil, "\(label): \(String(describing: accepted))")
        var seen: Set<String> = [key]
        let refused: GardenCurriculumError? = refusal { () throws(GardenCurriculumError) in
            _ = try Compiler.checkAuthored(twin, index: 0, band: band, seen: &seen)
        }
        #expect(refused == .recipe(index: 0, reason: "duplicate"), "\(label)")
        #expect(refused?.reasonCode == "r3-g10.curriculum", "\(label)")
    }

    // MARK: Standard manifest

    @Test func standardManifestShape() {
        let standard: Manifest = Manifest.standard
        #expect(standard.id == "standing-wave-garden")
        var candidates: [UInt64] = []
        for text in Self.seedTexts {
            if let value = Manifest.asciiSeed(text) { candidates.append(value) }
        }
        #expect(candidates.count == 9)
        #expect(candidates.first == 0x5357_4741_5244_4E31)
        #expect(candidates.contains(standard.seed), "seed \(CurriculumText.seedHex(standard.seed))")
        #expect(standard.seed == Manifest.standardSeed)
        #expect(Curriculum.schema == 1)
        #expect(Curriculum.resourceName == "StandingWaveGardenCurriculum")
        #expect(Manifest.perBand == 20)
        #expect(Manifest.authoredPerBand == 2)
        #expect(Manifest.bandCount == 5)
        #expect(Manifest.maxNoteLength == 80)
        #expect(Manifest.maxIDLength == 64)
        #expect(standard.shapes.count == 5)
        #expect(standard.authored.count == 10)
        // The spec's band table (data-model.md).
        let names: [String] = ["first-dial", "thorns-and-troughs", "two-walls", "changing-beds", "four-walls"]
        let walls: [ClosedRange<Int>] = [1...1, 1...2, 2...2, 2...3, 3...4]
        let widths: [ClosedRange<Int>] = [12...24, 16...32, 24...48, 32...64, 48...96]
        let dials: [ClosedRange<Int>] = [1...1, 2...2, 2...3, 3...3, 3...4]
        let wallDials: [Int] = [1, 1, 2, 2, 3]
        let modeDials: [Int] = [1, 1, 1, 2, 2]
        let wallList: [ClosedRange<Int>] = [2...4, 3...6, 5...8, 4...8, 5...8]
        let modeList: [ClosedRange<Int>] = [2...3, 2...4, 2...4, 3...5, 3...6]
        let seeds: [ClosedRange<Int>] = [1...2, 2...3, 3...5, 4...6, 5...8]
        let thorns: [ClosedRange<Int>] = [0...0, 1...2, 1...3, 1...3, 2...4]
        let halfWidth: [ClosedRange<Int>] = [0...3, 1...4, 1...4, 1...5, 1...5]
        let moves: [ClosedRange<Int>] = [1...3, 2...5, 3...7, 4...9, 5...12]
        let slack: [Int] = [4, 3, 3, 2, 2]
        for band in 0..<standard.shapes.count {
            let shape: GardenBandShape = standard.shapes[band]
            #expect(shape.name == names[band], "band \(band)")
            #expect(shape.walls == walls[band], "band \(band)")
            #expect(shape.widths == widths[band], "band \(band)")
            #expect(shape.dials == dials[band], "band \(band)")
            #expect(shape.wallDials == wallDials[band], "band \(band)")
            #expect(shape.modeDials == modeDials[band], "band \(band)")
            #expect(shape.wallList == wallList[band], "band \(band)")
            #expect(shape.modeList == modeList[band], "band \(band)")
            #expect(shape.maxAmplitude == 4, "band \(band)")
            #expect(shape.seeds == seeds[band], "band \(band)")
            #expect(shape.thorns == thorns[band], "band \(band)")
            #expect(shape.halfWidth == halfWidth[band], "band \(band)")
            #expect(shape.moves == moves[band], "band \(band)")
            #expect(shape.slack == slack[band], "band \(band)")
            #expect(shape.attempts >= 1 && shape.attempts <= 10_000, "band \(band)")
            // A band's ideas are exactly those introduced in it or earlier; never `practice`.
            var expected: Set<GardenIdea> = []
            for (idea, introduced) in Self.introductionBand where introduced <= band { expected.insert(idea) }
            #expect(shape.ideas == expected, "band \(band)")
        }
        var ideas: [GardenIdea?] = []
        for recipe in standard.authored { ideas.append(recipe.idea) }
        let expectedIdeas: [GardenIdea?] = Self.authoredIdeas
        #expect(ideas == expectedIdeas)
        for index in 0..<standard.authored.count {
            let recipe: GardenRecipe = standard.authored[index]
            let note: String = recipe.note ?? ""
            #expect(!note.isEmpty && note.count <= Manifest.maxNoteLength, "\(note)")
            #expect(recipe.target.walls.count == recipe.walls.count, "authored \(index)")
            #expect(recipe.target.modes.count == recipe.beds.count, "authored \(index)")
            for wall in 0..<recipe.walls.count where !recipe.walls[wall].isAdjustable {
                #expect(recipe.target.walls[wall] == recipe.walls[wall].position, "authored \(index) wall \(wall)")
            }
            for bed in 0..<recipe.beds.count where !recipe.beds[bed].isAdjustable {
                #expect(recipe.target.modes[bed] == recipe.beds[bed].mode, "authored \(index) bed \(bed)")
            }
            #expect(recipe.start != recipe.target, "authored \(index)")
            #expect((0...10).contains(recipe.slack), "authored \(index)")
        }
    }

    // MARK: Authored recipes (research D9; T-R03G1003-020)

    @Test(arguments: 0..<10) func authoredRecipePassesTheChecks(index: Int) throws {
        let recipe: GardenRecipe = Manifest.standard.authored[index]
        let band: Int = index / Manifest.authoredPerBand
        let catalogIndex: Int = Self.bandStart(band) + index % Manifest.authoredPerBand
        #expect(recipe.idea == Self.authoredIdeas[index], "authored \(index)")
        let level: Level = try Compiler.level(from: recipe, id: Self.levelID(catalogIndex), budget: Self.budgetCap)
        #expect(level.startSetting == recipe.start, "authored \(index)")
        #expect(level.settingCount <= 3_072, "authored \(index) settings \(level.settingCount)")
        let accepted: Result<GardenWitness, CurriculumRejection> = Compiler.accept(
            level, target: recipe.target, moves: 1...Self.budgetCap, slack: recipe.slack)
        guard case .success(let witness) = accepted else {
            Issue.record("authored \(index) refused: \(accepted)")
            return
        }
        #expect(witness.solutionCount == 1, "authored \(index)")
        #expect(witness.target == recipe.target, "authored \(index)")
        #expect(witness.moveCount + recipe.slack <= Self.budgetCap, "authored \(index)")
        #expect(witness.contrast != nil, "authored \(index)")
        let certificate: ProductRefutation = try #require(witness.certificate, "authored \(index)")
        #expect(try Replay.verifyCertificate(level, certificate) == 1, "authored \(index)")
        let solutions: [GardenSetting] = Self.bruteForce(level)
        let expected: [GardenSetting] = [recipe.target]
        #expect(solutions == expected, "authored \(index)")
        print("PROBE curriculum-authored \(index) moves \(witness.moveCount) settings \(level.settingCount) "
              + "work \(witness.work) certificate \(certificate.entries.count)")

        let used: Set<GardenIdea> = Compiler.ideas(level)
        #expect(!used.contains(.practice), "authored \(index)")
        if let idea = recipe.idea, idea != .practice {
            #expect(used.contains(idea), "authored \(index) does not use \(idea): \(used)")
        }
        for idea in used {
            let introduced: Int = Self.introductionBand[idea] ?? Int.max
            #expect(introduced <= band, "authored \(index) uses \(idea) before band \(introduced)")
        }
    }

    // MARK: Catalog (SC-001; T-R03G1003-011)

    @Test func catalogShapeAndIDs() throws {
        guard Self.compilesBands else { return }
        let catalog: Curriculum = try Self.freshCatalog()
        #expect(catalog.id == "standing-wave-garden")
        #expect(catalog.seed == Manifest.standard.seed)
        #expect(catalog.entries.count == Manifest.bandCount * Manifest.perBand)
        for i in 0..<catalog.entries.count {
            let entry: Entry = catalog.entries[i]
            #expect(entry.index == i)
            #expect(entry.band == i / Manifest.perBand)
            #expect(entry.world == i / 10 + 1, "\(entry.level.id)")
            #expect(entry.tier == entry.world, "\(entry.level.id)")
            #expect(entry.authored == (i % Manifest.perBand < Manifest.authoredPerBand), "\(entry.level.id)")
            #expect(entry.level.id == Self.levelID(i))
            #expect(entry.moveCount == entry.moves.count, "\(entry.level.id)")
            #expect(entry.moveCount >= 1, "\(entry.level.id)")
            #expect(entry.moveCount <= entry.level.budget, "\(entry.level.id)")
            #expect(entry.solutionCount == 1, "\(entry.level.id)")
            #expect(!entry.level.certifiedImpossible, "\(entry.level.id)")
        }
        #expect(Self.levelID(0) == "swg-001")
        #expect(Self.levelID(99) == "swg-100")
        var rejected: Int = 0
        for (_, count) in catalog.rejections { rejected += count }
        print("PROBE curriculum-rejections \(rejected) \(catalog.rejections)")
    }

    /// SC-R03G1003-001, 002: the solver re-finds the stored witness with one solution and a certificate re-checked to
    /// 1; the witness verifies and replays through the public play with a commit; the contrast breaks the garden.
    @Test(arguments: 0..<100) func uniqueCertifiedAnswerAndWitness(index: Int) throws {
        guard Self.compilesBands else { return }
        let entry: Entry = try Self.freshEntry(index)
        let level: Level = entry.level
        let id: String = level.id
        #expect(entry.index == index, "\(id)")

        let result: GardenSolverResult = try StandingWaveGardenSolver.solve(level, budget: Compiler.workBudget)
        guard case .solved(let solved) = result else {
            Issue.record("\(id) does not solve: \(result)")
            return
        }
        #expect(solved.solutionCount == 1, "\(id)")
        #expect(solved.target == entry.target, "\(id)")
        #expect(solved.moves == entry.moves, "\(id)")
        #expect(solved.changedVariables == entry.changedVariables, "\(id)")
        #expect(solved.work == entry.work, "\(id)")
        #expect(solved.contrast == entry.contrast, "\(id)")
        let certificate: ProductRefutation = try #require(solved.certificate, "\(id) has no certificate")
        #expect(try Replay.verifyCertificate(level, certificate) == 1, "\(id)")

        #expect(Replay.verify(level, witness: Self.witness(entry)), "\(id)")
        let slack: Int = Self.slack(of: entry)
        #expect(level.budget == entry.moveCount + slack, "\(id)")
        #expect(level.budget <= Self.budgetCap, "\(id)")
        if entry.authored {
            #expect((1...Self.budgetCap).contains(entry.moveCount), "\(id)")
        } else {
            #expect(Manifest.standard.shapes[entry.band].moves.contains(entry.moveCount), "\(id)")
        }

        // The witness actions (steps, then a commit) played through the public play.
        var play: Play = Play(level: level)
        let actions: [StandingWaveGardenAction] = Replay.actions(for: Self.witness(entry))
        #expect(actions.count == entry.moveCount + 1, "\(id)")
        for action in actions {
            if case .failure(let rejection) = play.apply(action) {
                Issue.record("\(id) refuses \(action): \(rejection)")
            }
        }
        #expect(play.outcome == .solved, "\(id)")
        #expect(play.setting == entry.target, "\(id)")
        #expect(play.moves == entry.moveCount, "\(id)")

        let contrast: GardenContrast = try #require(entry.contrast, "\(id) has no contrast")
        let puzzle: Puzzle = Puzzle(level: level)
        let moved: GardenSetting = try #require(puzzle.apply(contrast.move, to: entry.target), "\(id)")
        let judgement: GardenJudgement = Field.physicalJudge(level, moved)
        #expect(judgement != .solved, "\(id)")
        #expect(judgement == contrast.reason, "\(id)")
    }

    // MARK: Uniqueness (SC-002, SC-003; T-R03G1003-018)

    /// The brute force with the public physical judgement and `PuzzleValidator.certify` agree with count 1 on every
    /// level (at most 3,072 settings by the band table).
    @Test(arguments: 0..<100) func bruteForceAndCertify(index: Int) throws {
        guard Self.compilesBands else { return }
        let entry: Entry = try Self.freshEntry(index)
        let level: Level = entry.level
        #expect(level.settingCount <= Self.bruteForceCap, "\(level.id) settings \(level.settingCount)")
        guard level.settingCount <= Self.bruteForceCap else { return }

        let solutions: [GardenSetting] = Self.bruteForce(level)
        let expected: [GardenSetting] = [entry.target]
        #expect(solutions == expected, "\(level.id): solving settings \(solutions)")

        // Every board lies within the largest distance of the start, so this depth covers every board.
        let puzzle: Puzzle = Puzzle(level: level)
        let depth: Int = max(1, Self.largestDistance(level))
        let branching: Int = max(1, 2 * Field.variables(level).count)
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: depth, maxBranching: branching,
                                                        nodeBudget: 1_000_000)
        let puzzleLevel: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(
            rulesID: puzzle.rulesID, start: puzzle.start, solution: entry.moves, uniqueness: .goal, budget: budget)
        let certificate: PuzzleCertificate = PuzzleValidator.certify(puzzleLevel, rules: puzzle)
        #expect(certificate.verdict == .valid, "\(level.id)")
        #expect(certificate.shortest == entry.moveCount, "\(level.id)")
        #expect(certificate.solvedStates == 1, "\(level.id)")
    }

    @Test func noDuplicateFingerprintsOrGeometry() throws {
        guard Self.compilesBands else { return }
        let catalog: Curriculum = try Self.freshCatalog()
        var fingerprints: Set<String> = []
        var keys: Set<String> = []
        var largest: Int = 0
        for entry in catalog.entries {
            fingerprints.insert(entry.level.fingerprint)
            keys.insert(Compiler.geometryKey(entry.level))
            largest = max(largest, entry.level.settingCount)
        }
        #expect(fingerprints.count == catalog.entries.count)
        #expect(keys.count == catalog.entries.count)
        print("PROBE curriculum-largest-space \(largest)")
    }

    /// SC-R03G1003-003: a thorn-reordered twin (the first catalog level with two or more thorns) and, where `mirror`
    /// exists for a catalog level, its exact mirror twin share its geometry key, pass the authored check on their own
    /// and are refused `duplicate` by the seen check once its key is known.
    @Test func twinsShareTheKeyAndAreRefused() throws {
        guard Self.compilesBands else { return }
        let catalog: Curriculum = try Self.freshCatalog()

        var reorderedFound: Bool = false
        for entry in catalog.entries where !reorderedFound && entry.level.thorns.count >= 2 {
            reorderedFound = true
            let level: Level = entry.level
            let key: String = Compiler.geometryKey(level)
            var twin: GardenRecipe = Self.recipe(of: level, target: entry.target, slack: Self.slack(of: entry))
            twin = Self.rebuilt(twin, thorns: Array(level.thorns.reversed()))
            let built: Level = try Compiler.level(from: twin, id: level.id, budget: level.budget)
            #expect(built.fingerprint != level.fingerprint, "\(level.id)")
            #expect(Compiler.geometryKey(built) == key, "\(level.id)")
            #expect(Field.judge(built, twin.target) == .solved, "\(level.id)")
            print("PROBE curriculum-twin-reordered \(level.id)")
            Self.expectRefusedTwin(twin, key: key, band: entry.band, label: "reordered twin of \(level.id)")
        }
        #expect(reorderedFound, "no catalog level with two thorns")

        var mirrors: Int = 0
        for entry in catalog.entries where mirrors == 0 {
            let level: Level = entry.level
            guard let image = Compiler.mirror(level), image.fingerprint != level.fingerprint else { continue }
            mirrors += 1
            let key: String = Compiler.geometryKey(level)
            let target: GardenSetting = Self.mirrored(entry.target, width: level.width)
            let twin: GardenRecipe = Self.recipe(of: image, target: target, slack: Self.slack(of: entry))
            #expect(Compiler.geometryKey(image) == key, "\(level.id)")
            #expect(Field.judge(image, target) == .solved, "\(level.id)")
            print("PROBE curriculum-twin-mirror \(level.id)")
            // An even-mode mirror negates the sockets, so its ideas may differ (a trough, a resting seed): it is
            // checked against the last band, where every idea is taught, so only the key decides.
            Self.expectRefusedTwin(twin, key: key, band: Manifest.bandCount - 1,
                                   label: "mirror twin of \(level.id)")
        }
        print("PROBE curriculum-mirror-twins \(mirrors)")
    }

    // MARK: Variety (FR-011; T-R03G1003-011)

    @Test func varietyFromThePlanner() throws {
        guard Self.compilesBands else { return }
        let catalog: Curriculum = try Self.freshCatalog()
        let spec: VarietySpec = Compiler.varietySpec
        #expect(spec.scope == "r03-g10")
        let planned: [LevelVariety] = LevelVarietyPlanner.planCurriculum(
            spec, seed: Manifest.standard.seed, bands: Manifest.bandCount, perBand: Manifest.perBand)
        #expect(planned.count == catalog.entries.count)
        let palettes: Set<String> = Set(spec.palettes)
        for index in 0..<min(planned.count, catalog.entries.count) {
            let entry: Entry = catalog.entries[index]
            #expect(palettes.contains(entry.palette), "\(entry.level.id) palette \(entry.palette)")
            #expect(entry.palette == planned[index].paletteID, "\(entry.level.id)")
            #expect(entry.variety == planned[index].values, "\(entry.level.id)")
        }
    }

    // MARK: Digest and resource (SC-004; T-R03G1003-014)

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
        guard Self.compilesBands else { return }
        let catalog: Curriculum = try Self.freshCatalog()
        var text: String = catalog.id + "\n"
        for entry in catalog.entries {
            var walls: [String] = []
            for value in entry.target.walls { walls.append(String(value)) }
            var modes: [String] = []
            for value in entry.target.modes { modes.append(String(value)) }
            text += "\(entry.level.fingerprint) \(entry.moveCount) w=" + walls.joined(separator: ",") + ";m="
                + modes.joined(separator: ",") + "\n"
        }
        #expect(catalog.digest == StableHash.sha256Hex(Array(text.utf8)))
        let entry: Entry = try #require(catalog.entries.first)
        let line: String = Curriculum.digestLine(entry)
        #expect(line == entry.level.fingerprint + " " + String(entry.moveCount) + " " + entry.target.line)
        #expect(line.split(separator: " ").count == 3)
    }

    @Test(arguments: 0..<5) func bandEqualsFreshCompile(band: Int) throws {
        guard Self.compilesBands else { return }
        let fresh: [Entry] = try Self.freshPart(band).get().entries
        let catalog: Curriculum = try Self.catalog()
        let lower: Int = Self.bandStart(band)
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
        // compileBand returns the same entries as the detailed compilation; checked on bands 1–4 only, so band 5 is
        // never compiled twice (research D11).
        if band < 4 {
            let plain: [Entry] = try Compiler.compileBand(Manifest.standard, band: band)
            #expect(plain == fresh, "band \(band)")
        }
    }

    /// The stored rejection totals equal the sum of the five fresh bands' counts.
    @Test func rejectionTotalsEqualFreshCompile() throws {
        guard Self.compilesBands else { return }
        let catalog: Curriculum = try Self.catalog()
        let fresh: Curriculum = try Self.freshCatalog()
        #expect(fresh.rejections == catalog.rejections)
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
        // Sorted keys: the document opens with its first key in byte order and ends with one LF.
        let text: String = String(decoding: stored, as: UTF8.self)
        #expect(text.hasPrefix("{\"digest\":\""))
        #expect(text.hasSuffix("}\n"))
        #expect(!text.contains("\r"))
        print("PROBE curriculum-bytes \(stored.count)")
        #expect(stored.count < 1_000_000)
        let decoded: Curriculum = try Curriculum.decode(stored)
        #expect(decoded == catalog)
        #expect(decoded.encoded() == data)
        #expect(decoded.digest == catalog.digest)
    }

    /// `decode(encoded())` returns the fresh catalog (before any resource exists).
    @Test func freshCatalogRoundTrips() throws {
        guard Self.compilesBands else { return }
        let catalog: Curriculum = try Self.freshCatalog()
        let data: Data = catalog.encoded()
        #expect(data.last == 0x0A)
        let text: String = String(decoding: data, as: UTF8.self)
        #expect(text.hasPrefix("{\"digest\":\""))
        #expect(text.hasSuffix("}\n"))
        let decoded: Curriculum = try Curriculum.decode(data)
        #expect(decoded == catalog)
        #expect(decoded.encoded() == data)
    }

    /// US2 scenario 2 (band 1 only): another seed changes band 1's first drawn recipe and none of its authored levels.
    @Test func anotherSeedChangesOnlyGeneratedLevels() throws {
        let standard: Manifest = Manifest.standard
        let other: Manifest = try #require(Self.reseeded(standard.seed ^ 1))
        #expect(other.authored == standard.authored)
        let band: Int = 0
        // The first generated position of the band: authored recipes use no draw.
        let index: Int = Self.bandStart(band) + Manifest.authoredPerBand
        let shape: GardenBandShape = standard.shapes[band]
        let first: GardenRecipe? = Self.firstDrawn(shape, seed: standard.seed, index: index)
        let second: GardenRecipe? = Self.firstDrawn(shape, seed: other.seed, index: index)
        #expect(first != nil && second != nil, "band \(band)")
        #expect(first != second, "band \(band): another seed draws the same first recipe")
        for position in 0..<Manifest.authoredPerBand {
            let catalogIndex: Int = Self.bandStart(band) + position
            let mine: GardenRecipe = standard.authored[band * Manifest.authoredPerBand + position]
            let theirs: GardenRecipe = other.authored[band * Manifest.authoredPerBand + position]
            let id: String = Self.levelID(catalogIndex)
            let built: Level = try Compiler.level(from: mine, id: id, budget: Self.budgetCap)
            let rebuilt: Level = try Compiler.level(from: theirs, id: id, budget: Self.budgetCap)
            #expect(rebuilt == built, "\(id)")
        }
    }

    // MARK: Teaching (SC-005, SC-006; T-R03G1003-020)

    @Test func authoredLevelsOpenEachBand() throws {
        guard Self.compilesBands else { return }
        let catalog: Curriculum = try Self.freshCatalog()
        let authored: [GardenRecipe] = Manifest.standard.authored
        for band in 0..<Manifest.bandCount {
            for position in 0..<Manifest.perBand {
                let entry: Entry = catalog.entries[Self.bandStart(band) + position]
                guard position < Manifest.authoredPerBand else {
                    #expect(entry.idea == nil && entry.note == nil, "\(entry.level.id)")
                    #expect(!entry.authored, "\(entry.level.id)")
                    continue
                }
                let recipe: GardenRecipe = authored[band * Manifest.authoredPerBand + position]
                #expect(entry.authored, "\(entry.level.id)")
                #expect(entry.idea != nil && entry.idea == recipe.idea, "\(entry.level.id)")
                #expect(entry.note != nil && entry.note == recipe.note, "\(entry.level.id)")
                let note: String = entry.note ?? ""
                #expect(!note.isEmpty && note.count <= Manifest.maxNoteLength, "\(entry.level.id)")
                let rebuilt: Level = try Compiler.level(from: recipe, id: entry.level.id, budget: entry.level.budget)
                #expect(rebuilt == entry.level, "\(entry.level.id)")
                #expect(entry.target == recipe.target, "\(entry.level.id)")
                #expect(entry.level.startSetting == recipe.start, "\(entry.level.id)")
                #expect(entry.level.budget == entry.moveCount + recipe.slack, "\(entry.level.id)")
                #expect(entry.level.startSetting != entry.target, "\(entry.level.id)")
            }
        }
    }

    @Test func noIdeaBeforeItsIntroduction() throws {
        for idea in GardenIdea.allCases where idea != .practice {
            #expect(Compiler.introduction(of: idea) == Self.introductionBand[idea], "\(idea)")
        }
        guard Self.compilesBands else { return }
        let catalog: Curriculum = try Self.freshCatalog()
        for index in 0..<Self.authoredIdeas.count {
            let catalogIndex: Int = Self.bandStart(index / Manifest.authoredPerBand) + index % Manifest.authoredPerBand
            #expect(catalog.entries[catalogIndex].idea == Self.authoredIdeas[index], "authored \(index)")
        }
        for entry in catalog.entries {
            let used: Set<GardenIdea> = Compiler.ideas(entry.level)
            #expect(!used.contains(.practice), "\(entry.level.id)")
            for idea in used {
                let introduced: Int = Self.introductionBand[idea] ?? Int.max
                #expect(introduced <= entry.band, "\(entry.level.id) uses \(idea) before band \(introduced)")
                if !entry.authored {
                    #expect(Manifest.standard.shapes[entry.band].ideas.contains(idea), "\(entry.level.id) \(idea)")
                }
            }
            if let idea = entry.idea, idea != .practice {
                #expect(used.contains(idea), "\(entry.level.id) does not use \(idea)")
            }
        }
    }

    @Test func movesRiseWithinAndAcrossBands() throws {
        guard Self.compilesBands else { return }
        let catalog: Curriculum = try Self.freshCatalog()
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
            let shape: GardenBandShape = Manifest.standard.shapes[band]
            for value in moves { #expect(shape.moves.contains(value), "band \(band) moves \(value)") }
            medians.append(Self.median(moves))
        }
        print("PROBE curriculum-band-medians \(medians)")
        for band in 1..<medians.count {
            #expect(medians[band - 1] < medians[band], "medians \(medians)")
        }
    }

    // MARK: Refusals and exhaustion (SC-007; T-R03G1003-022)

    @Test func manifestRefusalsCarryTheReasonCode() {
        let standard: Manifest = Manifest.standard
        let shapes: [GardenBandShape] = standard.shapes
        let authored: [GardenRecipe] = standard.authored
        var shapes4: [GardenBandShape] = shapes
        shapes4.removeLast()
        var authored9: [GardenRecipe] = authored
        authored9.removeLast()

        // Shape refusals, one per field and bound, in the check order.
        var shapeCases: [(Int, GardenBandShape, String)] = []
        shapeCases.append((0, Self.reshaped(shapes[0], name: ""), "name"))
        shapeCases.append((0, Self.reshaped(shapes[0], name: String(repeating: "b", count: 33)), "name"))
        shapeCases.append((0, Self.reshaped(shapes[0], walls: 0...1), "walls"))
        shapeCases.append((4, Self.reshaped(shapes[4], walls: 3...5), "walls"))
        shapeCases.append((1, Self.reshaped(shapes[1], widths: 7...32), "widths"))
        shapeCases.append((4, Self.reshaped(shapes[4], widths: 48...97), "widths"))
        shapeCases.append((1, Self.reshaped(shapes[1], dials: 0...2), "dials"))
        shapeCases.append((4, Self.reshaped(shapes[4], dials: 3...10), "dials"))
        shapeCases.append((0, Self.reshaped(shapes[0], wallDials: -1), "wallDials"))
        shapeCases.append((0, Self.reshaped(shapes[0], wallDials: 2), "wallDials"))
        shapeCases.append((0, Self.reshaped(shapes[0], modeDials: -1), "modeDials"))
        shapeCases.append((0, Self.reshaped(shapes[0], modeDials: 3), "modeDials"))
        shapeCases.append((2, Self.reshaped(shapes[2], wallList: 1...8), "wallList"))
        shapeCases.append((2, Self.reshaped(shapes[2], wallList: 5...17), "wallList"))
        shapeCases.append((2, Self.reshaped(shapes[2], modeList: 1...4), "modeList"))
        shapeCases.append((2, Self.reshaped(shapes[2], modeList: 2...7), "modeList"))
        shapeCases.append((2, Self.reshaped(shapes[2], maxAmplitude: 0), "maxAmplitude"))
        shapeCases.append((2, Self.reshaped(shapes[2], maxAmplitude: 5), "maxAmplitude"))
        shapeCases.append((3, Self.reshaped(shapes[3], seeds: 0...6), "seeds"))
        shapeCases.append((3, Self.reshaped(shapes[3], seeds: 4...13), "seeds"))
        shapeCases.append((3, Self.reshaped(shapes[3], thorns: -1...3), "thorns"))
        shapeCases.append((3, Self.reshaped(shapes[3], thorns: 1...13), "thorns"))
        shapeCases.append((3, Self.reshaped(shapes[3], halfWidth: 1...17), "halfWidth"))
        var practising: Set<GardenIdea> = shapes[1].ideas
        practising.insert(.practice)
        shapeCases.append((1, Self.reshaped(shapes[1], ideas: practising), "ideas"))
        shapeCases.append((3, Self.reshaped(shapes[3], moves: 0...3), "moves"))
        shapeCases.append((3, Self.reshaped(shapes[3], moves: 4...33), "moves"))
        shapeCases.append((4, Self.reshaped(shapes[4], slack: 11), "slack"))
        shapeCases.append((4, Self.reshaped(shapes[4], slack: -1), "slack"))
        shapeCases.append((0, Self.reshaped(shapes[0], attempts: 0), "attempts"))
        shapeCases.append((4, Self.reshaped(shapes[4], attempts: 10_001), "attempts"))

        // Recipe refusals, generic over the authored recipes (no value of agent E's recipes is assumed).
        var recipeCases: [(Int, GardenRecipe, String)] = []
        recipeCases.append((0, Self.rebuilt(authored[0], width: 7), "r3-g10.width"))
        recipeCases.append((1, Self.rebuilt(authored[1], seeds: []), "r3-g10.seedCount"))
        var badSeeds: [Seed] = authored[2].seeds
        let seed: Seed = badSeeds[0]
        badSeeds[0] = Seed(position: seed.position, lo: seed.hi + 1, hi: seed.hi)
        recipeCases.append((2, Self.rebuilt(authored[2], seeds: badSeeds), "r3-g10.window"))
        // The start never solves a catalog level (one solving setting, the target, which differs from the start).
        recipeCases.append((3, Self.rebuilt(authored[3], target: authored[3].start), "target"))
        var offBoard: GardenSetting = authored[4].target
        offBoard.walls.append(offBoard.walls.last ?? 2)
        recipeCases.append((4, Self.rebuilt(authored[4], target: offBoard), "target"))
        let emptyTarget: GardenSetting = GardenSetting(walls: [], modes: [])
        recipeCases.append((5, Self.rebuilt(authored[5], target: emptyTarget), "target"))
        let startWalls: [Wall] = Self.wallsAtTarget(authored[5])
        let startBeds: [Bed] = Self.bedsAtTarget(authored[5])
        recipeCases.append((5, Self.rebuilt(authored[5], walls: startWalls, beds: startBeds), "start"))
        recipeCases.append((6, Self.rebuilt(authored[6], slack: 11), "slack"))
        recipeCases.append((6, Self.rebuilt(authored[6], slack: -1), "slack"))
        let missingIdea: GardenIdea? = nil
        recipeCases.append((7, Self.rebuilt(authored[7], idea: .some(missingIdea)), "idea"))
        let tooLong: String? = String(repeating: "n", count: 81)
        recipeCases.append((8, Self.rebuilt(authored[8], note: .some(tooLong)), "note"))
        let empty: String? = ""
        recipeCases.append((9, Self.rebuilt(authored[9], note: .some(empty)), "note"))
        let missingNote: String? = nil
        recipeCases.append((0, Self.rebuilt(authored[0], note: .some(missingNote)), "note"))

        var cases: [(GardenCurriculumError?, GardenCurriculumError)] = []
        cases.append((Self.refusal(shapes: shapes, authored: authored, id: "Standing_Wave_Garden"), .manifest("id")))
        cases.append((Self.refusal(shapes: shapes, authored: authored, id: ""), .manifest("id")))
        cases.append((Self.refusal(shapes: shapes, authored: authored, id: String(repeating: "g", count: 65)),
                      .manifest("id")))
        cases.append((Self.refusal(shapes: shapes4, authored: authored), .manifest("shapes")))
        cases.append((Self.refusal(shapes: shapes, authored: authored9), .manifest("authored")))
        for (band, shape, reason) in shapeCases {
            var list: [GardenBandShape] = shapes
            list[band] = shape
            cases.append((Self.refusal(shapes: list, authored: authored), .shape(band: band, reason: reason)))
        }
        for (index, recipe, reason) in recipeCases {
            var list: [GardenRecipe] = authored
            list[index] = recipe
            cases.append((Self.refusal(shapes: shapes, authored: list), .recipe(index: index, reason: reason)))
        }
        // The id is checked before the shapes, the shape count before the recipe count, the shapes before the
        // recipes, an earlier band before a later one, an earlier recipe before a later one.
        var both: [GardenBandShape] = shapes
        both[4] = Self.reshaped(shapes[4], slack: 11)
        var bothRecipes: [GardenRecipe] = authored
        bothRecipes[0] = Self.rebuilt(authored[0], slack: 11)
        bothRecipes[9] = Self.rebuilt(authored[9], width: 7)
        cases.append((Self.refusal(shapes: both, authored: bothRecipes, id: "Garden"), .manifest("id")))
        cases.append((Self.refusal(shapes: shapes4, authored: authored9), .manifest("shapes")))
        cases.append((Self.refusal(shapes: both, authored: bothRecipes), .shape(band: 4, reason: "slack")))
        both[1] = Self.reshaped(shapes[1], attempts: 10_001)
        cases.append((Self.refusal(shapes: both, authored: bothRecipes), .shape(band: 1, reason: "attempts")))
        cases.append((Self.refusal(shapes: shapes, authored: bothRecipes), .recipe(index: 0, reason: "slack")))
        // Within one shape the earlier field is named first (moves before slack before attempts).
        let many: GardenBandShape = Self.reshaped(shapes[2], moves: 0...3, slack: 11, attempts: 10_001)
        var manyList: [GardenBandShape] = shapes
        manyList[2] = many
        cases.append((Self.refusal(shapes: manyList, authored: authored), .shape(band: 2, reason: "moves")))

        #expect(cases.count >= 6)
        for (found, expected) in cases {
            #expect(found == expected)
            #expect(found?.reasonCode == "r3-g10.curriculum")
        }
        #expect(Self.refusal(shapes: shapes, authored: authored) == nil)
        #expect(Self.refusal(shapes: shapes, authored: authored, id: String(repeating: "g", count: 64)) == nil)
    }

    /// `recipe`'s walls with every start position set to the target's.
    static func wallsAtTarget(_ recipe: GardenRecipe) -> [Wall] {
        var list: [Wall] = []
        for index in 0..<recipe.walls.count {
            let allowed: [Int] = recipe.walls[index].allowedPositions
            list.append(Wall(position: recipe.target.walls[index], allowedPositions: allowed))
        }
        return list
    }

    /// `recipe`'s beds with every start mode set to the target's.
    static func bedsAtTarget(_ recipe: GardenRecipe) -> [Bed] {
        var list: [Bed] = []
        for index in 0..<recipe.beds.count {
            let bed: Bed = recipe.beds[index]
            list.append(Bed(mode: recipe.target.modes[index], allowedModes: bed.allowedModes, amplitude: bed.amplitude))
        }
        return list
    }

    @Test func oneAttemptBandIsExhausted() throws {
        let standard: Manifest = Manifest.standard
        var shapes: [GardenBandShape] = standard.shapes
        // One wall of at most 4 positions or one mode of at most 3: at most 3 steps from any target, so no start lies
        // 25 … 30 steps away.
        shapes[0] = Self.reshaped(shapes[0], moves: 25...30, attempts: 1)
        let manifest: Manifest = try Manifest(id: standard.id, seed: standard.seed, shapes: shapes,
                                              authored: standard.authored)
        let found: GardenCurriculumError? = Self.refusal { () throws(GardenCurriculumError) in
            _ = try Compiler.compileBand(manifest, band: 0)
        }
        #expect(found?.reasonCode == "r3-g10.curriculum")
        guard case .some(.exhausted(let band, let level, let rejections)) = found else {
            Issue.record("expected exhaustion, found \(String(describing: found))")
            return
        }
        #expect(band == 0)
        #expect(level == Manifest.authoredPerBand)
        var total: Int = 0
        for (_, count) in rejections { total += count }
        #expect(total == 1, "rejections \(rejections)")
        print("PROBE curriculum-exhausted \(rejections)")
        // No partial catalog: the whole compilation refuses with the same error (band 0 is compiled first).
        let whole: GardenCurriculumError? = Self.refusal { () throws(GardenCurriculumError) in
            _ = try Compiler.compile(manifest)
        }
        #expect(whole == found)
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
        var inputs: [(Data, GardenCurriculumError)] = []
        inputs.append((schemaTwo, .schema(2)))
        inputs.append((tampered, .digest))
        inputs.append((shortSeed, .resource))
        inputs.append((upperSeed, .resource))
        inputs.append((malformed, .resource))
        inputs.append((placeholder, .resource))
        for (data, expected) in inputs {
            let found: GardenCurriculumError? = Self.refusal { () throws(GardenCurriculumError) in
                _ = try Curriculum.decode(data)
            }
            #expect(found == expected)
            #expect(found?.reasonCode == "r3-g10.curriculum")
        }
        let accepted: GardenCurriculumError? = Self.refusal { () throws(GardenCurriculumError) in
            _ = try Curriculum.decode(empty.encoded())
        }
        #expect(accepted == nil)
    }

    /// A stored entry whose level is noncanonical or out of range, or whose move row, move count, contrast text,
    /// idea, world or tier is malformed, is refused as `resource`; a tampered digest as `digest`. The entry is the
    /// first of the fresh band 0 (an authored level with idea, note and contrast).
    @Test func malformedStoredEntriesAreRefused() throws {
        guard Self.compilesBands else { return }
        let entry: Entry = try Self.freshEntry(0)
        let single: Curriculum = Curriculum(id: Manifest.standard.id, seed: Manifest.standard.seed, entries: [entry],
                                            rejections: [:])
        let text: String = String(decoding: single.encoded(), as: UTF8.self)
        var bad: [String] = []

        let move: StandingWaveGardenPuzzle.Move = try #require(entry.moves.first)
        let control: String = move.dial.controlID
        let row: String = "\"moves\":[[\"\(control)\",\(move.direction)]"
        #expect(text.contains(row))
        bad.append(text.replacingOccurrences(of: row, with: "\"moves\":[[\"wall.0\",\(move.direction)]"))
        bad.append(text.replacingOccurrences(of: row, with: "\"moves\":[[\"\(control)0\",\(move.direction)]"))
        bad.append(text.replacingOccurrences(of: row, with: "\"moves\":[[\"\(control)\",2]"))
        bad.append(text.replacingOccurrences(of: row, with: "\"moves\":[[\"\(control)\",0]"))
        bad.append(text.replacingOccurrences(of: row, with: "\"moves\":[[\"\(control)\"]"))
        bad.append(text.replacingOccurrences(of: row, with: "\"moves\":[[\"\(control)\",\(move.direction),0]"))

        let count: String = "\"moveCount\":\(entry.moveCount),"
        #expect(text.contains(count))
        bad.append(text.replacingOccurrences(of: count, with: "\"moveCount\":\(entry.moveCount + 1),"))

        let idea: String = "\"idea\":\"" + (entry.idea?.rawValue ?? "") + "\""
        #expect(text.contains(idea))
        bad.append(text.replacingOccurrences(of: idea, with: "\"idea\":\"spirals\""))

        let contrast: GardenContrast = try #require(entry.contrast)
        let reason: String = "\"reason\":\"" + contrast.reason.canonicalText + "\""
        #expect(text.contains(reason))
        bad.append(text.replacingOccurrences(of: reason, with: "\"reason\":\"solved\""))
        bad.append(text.replacingOccurrences(of: reason, with: "\"reason\":\"thornSnagged:0,-0,1\""))
        bad.append(text.replacingOccurrences(of: reason, with: "\"reason\":\"seedOutsideSocket:00,1\""))

        // World and tier: the world is the entry's last key, the tier sits before `variety`.
        let world: String = "\"world\":\(entry.world)}"
        #expect(text.contains(world))
        bad.append(text.replacingOccurrences(of: world, with: "\"world\":\(entry.world + 1)}"))
        let tier: String = "\"tier\":\(entry.tier),"
        #expect(text.contains(tier))
        bad.append(text.replacingOccurrences(of: tier, with: "\"tier\":\(entry.tier + 1),"))

        // A level object with an unknown key re-encodes to bytes the level decoder calls noncanonical.
        let levelStart: String = "\"level\":{\"beds\":["
        #expect(text.contains(levelStart))
        bad.append(text.replacingOccurrences(of: levelStart, with: "\"level\":{\"aaa\":0,\"beds\":["))
        // A budget of 0 is refused by the level rules.
        let budget: String = "\"budget\":\(entry.level.budget),\"certifiedImpossible\""
        #expect(text.contains(budget))
        bad.append(text.replacingOccurrences(of: budget, with: "\"budget\":0,\"certifiedImpossible\""))

        for corrupted in bad {
            #expect(corrupted != text)
            // The entry checks run before the digest check, so each corruption is refused as `resource`.
            let found: GardenCurriculumError? = Self.refusal { () throws(GardenCurriculumError) in
                _ = try Curriculum.decode(Data(corrupted.utf8))
            }
            #expect(found == .resource, "\(String(describing: found))")
            #expect(found?.reasonCode == "r3-g10.curriculum")
        }
        let zeros: String = String(repeating: "0", count: 64)
        let tampered: String = text.replacingOccurrences(of: single.digest, with: zeros)
        let digestRefusal: GardenCurriculumError? = Self.refusal { () throws(GardenCurriculumError) in
            _ = try Curriculum.decode(Data(tampered.utf8))
        }
        #expect(digestRefusal == .digest)
        let intact: GardenCurriculumError? = Self.refusal { () throws(GardenCurriculumError) in
            _ = try Curriculum.decode(Data(text.utf8))
        }
        #expect(intact == nil)
    }

    @Test func storedTextRoundTrips() {
        var dials: [GardenDial] = []
        dials.append(.mode(bed: 0))
        dials.append(.wall(index: 1))
        dials.append(.mode(bed: 4))
        dials.append(.wall(index: 3))
        for dial in dials {
            for direction in [1, -1] {
                #expect(Curriculum.move(control: dial.controlID, direction: direction)
                        == StandingWaveGardenPuzzle.Move(dial: dial, direction: direction))
            }
        }
        let badControls: [String] = ["", "bed", "bed0", "bed.0", "bed01.mode", "bed-1.mode", "Bed0.mode",
                                     "bed0.colour", "bed0.position", "wall0.mode", "wall0.position.1", "wall.position"]
        for text in badControls { #expect(Curriculum.move(control: text, direction: 1) == nil, "\(text)") }
        #expect(Curriculum.move(control: "wall0.position", direction: 0) == nil)
        #expect(Curriculum.move(control: "wall0.position", direction: 2) == nil)
        #expect(Curriculum.move(control: "bed0.mode", direction: -2) == nil)

        var judgements: [GardenJudgement] = []
        judgements.append(.seedOutsideSocket(seed: 0, height: 0))
        judgements.append(.seedOutsideSocket(seed: 3, height: -12))
        judgements.append(.seedOutsideSocket(seed: 11, height: 64))
        judgements.append(.thornSnagged(thorn: 0, low: 0, high: 22))
        judgements.append(.thornSnagged(thorn: 5, low: -20, high: -3))
        for judgement in judgements {
            #expect(Curriculum.judgement(text: judgement.canonicalText) == judgement, "\(judgement.canonicalText)")
        }
        let badJudgements: [String] = [
            "", "solved", "impossible", "seedOutsideSocket", "seedOutsideSocket:", "seedOutsideSocket:1",
            "seedOutsideSocket:01,2", "seedOutsideSocket:1,02", "seedOutsideSocket:1,-0", "seedOutsideSocket:1,+2",
            "seedOutsideSocket:-1,2", "seedOutsideSocket:1,--2", "seedOutsideSocket:1,2,3", "seedOutsideSocket:1,",
            "thornSnagged:0,1", "thornSnagged:0,1,2,3", "thornSnagged:0,1,", "ThornSnagged:0,1,2",
            "thornSnagged:0:1,2", "thornSnagged:0,-01,2",
        ]
        for text in badJudgements { #expect(Curriculum.judgement(text: text) == nil, "\(text)") }
        #expect(Curriculum.signedInteger("-7") == -7)
        #expect(Curriculum.signedInteger("0") == 0)
        #expect(Curriculum.signedInteger("-") == nil)
    }

    @Test func extremeSeedsAreAccepted() {
        let zero: Manifest? = Self.reseeded(0)
        let largest: Manifest? = Self.reseeded(UInt64.max)
        #expect(zero?.seed == 0)
        #expect(largest?.seed == UInt64.max)
        #expect(CurriculumText.seedHex(UInt64.max) == "ffffffffffffffff")
        #expect(CurriculumText.seedHex(0) == "0000000000000000")
        var catalogs: [Curriculum] = []
        catalogs.append(Curriculum(id: "seeds", seed: 0, entries: [], rejections: [:]))
        catalogs.append(Curriculum(id: "seeds", seed: UInt64.max, entries: [], rejections: [:]))
        for catalog in catalogs {
            let decoded: Result<Curriculum, GardenCurriculumError> = Result { () throws(GardenCurriculumError) in
                try Curriculum.decode(catalog.encoded())
            }
            #expect((try? decoded.get()) == catalog)
        }
    }
}
