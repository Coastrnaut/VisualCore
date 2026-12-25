// SinewaveSculptorCurriculumTests — feature R03-G11-03 T-R03G1103-010, 013, 017, 019, 021 (agent D)
// (FR-R03G1103-001 … 012; SC-R03G1103-001 … 007; clarifications 2 and 4; research D5 … D7, D9 … D11;
// contracts/curriculum.md). Each band of the standard manifest is compiled once per process (a shared static per band,
// `Compiler.compileDetailed`; `PROBE curriculum-compile-seconds <s> band <b>`, no time assertion; band 5 never twice)
// and the fresh catalog is checked: 100 entries, 20 per band in band order, ids ss-001 … ss-100, world index / 10 + 1
// and tier = world; per level the solver finds the stored witness with exactly one solving setting in the whole space
// and a certificate that `SinewaveSculptorReplay.verifyCertificate` re-checks to 1, the witness verifies with
// `SinewaveSculptorReplay.verify`, its actions (`SinewaveSculptorReplay.actions(for:)`: the steps, then a commit)
// played through `SinewaveSculptorPlay` leave it solved at the target with moveCount = moves.count ≤ budget = moveCount
// + slack ≤ 60, and the contrast breaks the loop with the stored judgement; a brute force with
// `SinewaveSculptorLoop.physicalJudge` finds exactly the target and `PuzzleValidator.certify` with
// `SinewaveSculptorPuzzle` (uniqueness `.goal`) is valid with shortest == moveCount on every level (at most 4,096
// settings by the band table); 0 duplicate fingerprints and geometry keys; a void-reordered copy and the
// quarter-turned, reflected and renumbered images (research D6) of catalog levels share their geometry key and are
// refused `duplicate` by the seen check. The 10 authored recipes pass the compiler's acceptance on their own and use
// their idea and no later one; the first 2 entries of each band are the authored recipes in order with idea and note;
// `practice` is never used; the generated moves never decrease within a band and the band medians of the 18 generated
// levels rise strictly; palettes and variety values equal `LevelVarietyPlanner.planCurriculum` of the compiler's
// variety specification for the standard seed.
//
// The stored resource (`SinewaveSculptorCurriculum.load()`, decoded once per process): its digest equals a pinned
// constant ("RECORD" until the writing run and two host runs agree; the test prints `PROBE curriculum-digest <value>`);
// each stored band encodes byte for byte equal to the fresh band; the stored rejection totals equal the sum of the
// fresh bands'; the file is the canonical encoding (sorted keys, final LF) of what it decodes to. With
// `VC_WRITE_CURRICULUM=<path>` the full catalog is compiled (`Compiler.compile`, the only compilation in that run) and
// written there instead, and every test that needs a fresh band returns at once. Another seed changes band 1's first
// drawn recipe and none of its authored levels; seeds 0 and UInt64.max are accepted. Refusals carry
// "r3-g11.curriculum": manifest, shape and recipe refusals in the check order, a band with 1 attempt and an
// unreachable move range fails with `.exhausted` and no partial catalog, stored-form refusals (schema 2, tampered
// digest, noncanonical or refused level, bad row, a row naming no dial of the level, bad reason text, a witness that
// does not verify, wrong world, tier or move count). Explicit types, plain loops (no nested literals), typed throws
// through `Result`; no `catch let … as`; no wall-clock assertion.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import SinewaveSculptorCore

@Suite struct SinewaveSculptorCurriculumTests {
    typealias Curriculum = SinewaveSculptorCurriculum
    typealias Manifest = SculptorCurriculumManifest
    typealias Compiler = SinewaveSculptorCompiler
    typealias Level = SinewaveSculptorLevel
    typealias Entry = SculptorCurriculumEntry
    typealias Puzzle = SinewaveSculptorPuzzle
    typealias Replay = SinewaveSculptorReplay
    typealias Loop = SinewaveSculptorLoop
    typealias Play = SinewaveSculptorPlay
    typealias Harmonic = SinewaveSculptorLevel.Harmonic
    typealias Box = SinewaveSculptorLevel.Box

    /// The pinned catalog digest ("RECORD" until the writing run and two host runs agree, T-R03G1103-027).
    static let pinnedDigest: String = "2a4f0f8ac48e3c86642bb0b52264ec6a5831c0a005aaff044fb7df6dcd448fe3"
    /// The 0-based band in which each idea is introduced (contracts/curriculum.md "Idea use").
    static let introductionBand: [SculptorIdea: Int] = [
        .amplitudeDial: 0, .phaseDial: 0, .void: 1, .twoDials: 1, .counterRotation: 2, .silence: 2, .threeDials: 3,
        .windowChain: 3, .fourHarmonics: 4,
    ]
    /// The authored ideas in written order (research D9).
    static let authoredIdeas: [SculptorIdea] = [
        .amplitudeDial, .phaseDial, .void, .twoDials, .counterRotation, .silence, .threeDials, .windowChain,
        .fourHarmonics, .practice,
    ]
    /// The archive's first-row seed, the first candidate of research D5 (the next 8 follow it in ascending order).
    static let firstSeedCandidate: UInt64 = 0x0000_6213_64d4_137a
    /// The largest setting count checked by the brute force and `PuzzleValidator.certify` (every level by the band
    /// table: at most 4,096).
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
    static let loaded: Result<Curriculum, SculptorCurriculumError> = Result { () throws(SculptorCurriculumError) in
        try Curriculum.load()
    }

    /// A band's fresh entries and rejection counts.
    typealias BandPart = (entries: [Entry], rejections: [String: Int])

    /// Band 0 of the standard manifest, compiled once per process.
    static let band0: Result<BandPart, SculptorCurriculumError> = timedBand(0)
    /// Band 1 of the standard manifest, compiled once per process.
    static let band1: Result<BandPart, SculptorCurriculumError> = timedBand(1)
    /// Band 2 of the standard manifest, compiled once per process.
    static let band2: Result<BandPart, SculptorCurriculumError> = timedBand(2)
    /// Band 3 of the standard manifest, compiled once per process.
    static let band3: Result<BandPart, SculptorCurriculumError> = timedBand(3)
    /// Band 4 of the standard manifest, compiled once per process.
    static let band4: Result<BandPart, SculptorCurriculumError> = timedBand(4)

    /// The shared compilation of `band` (entries and rejection counts).
    static func freshPart(_ band: Int) -> Result<BandPart, SculptorCurriculumError> {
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
    static func timedBand(_ band: Int) -> Result<BandPart, SculptorCurriculumError> {
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let result: Result<BandPart, SculptorCurriculumError> = Result { () throws(SculptorCurriculumError) in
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
        let result: Result<Manifest, SculptorCurriculumError> = Result { () throws(SculptorCurriculumError) in
            try Manifest(id: standard.id, seed: seed, shapes: standard.shapes, authored: standard.authored)
        }
        switch result {
        case .success(let manifest): return manifest
        case .failure: return nil
        }
    }

    // MARK: Helpers

    /// The id of catalog index `index`: "ss-" and index + 1 in three digits.
    static func levelID(_ index: Int) -> String {
        CurriculumText.levelID(prefix: "ss", index: index)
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

    /// The witness stored in `entry`, as `SinewaveSculptorReplay.verify` takes it.
    static func witness(_ entry: Entry) -> SculptorWitness {
        SculptorWitness(target: entry.target, moves: entry.moves, changedVariables: entry.changedVariables,
                        solutionCount: entry.solutionCount, work: entry.work, contrast: entry.contrast,
                        certificate: nil, contradictsFlag: false)
    }

    /// The largest step count between two boards of `level`: |allowed| − 1 per adjustable amplitude plus
    /// ⌊|allowed| / 2⌋ per adjustable phase (a ring).
    static func largestDistance(_ level: Level) -> Int {
        var total: Int = 0
        for dial in Loop.variables(level) {
            let size: Int = Loop.domain(level, dial).count
            switch dial {
            case .amplitude: total += size - 1
            case .phase: total += size / 2
            }
        }
        return total
    }

    /// Every setting the public physical judgement solves, over all domain values of the variables in odometer order
    /// (last variable fastest), fixed dials at their start. Cost: one judgement per setting; call only below
    /// ``bruteForceCap``.
    static func bruteForce(_ level: Level) -> [LoopSetting] {
        let variables: [LoopDial] = Loop.variables(level)
        var sizes: [Int] = []
        for variable in variables { sizes.append(Loop.domain(level, variable).count) }
        var values: [Int] = [Int](repeating: 0, count: variables.count)
        var found: [LoopSetting] = []
        for _ in 0..<level.settingCount {
            if let setting = Loop.setting(level, values: values), Loop.physicalJudge(level, setting) == .solved {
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
    static func refusal(_ body: () throws(SculptorCurriculumError) -> Void) -> SculptorCurriculumError? {
        let result: Result<Void, SculptorCurriculumError> = Result { () throws(SculptorCurriculumError) in
            try body()
        }
        switch result {
        case .success: return nil
        case .failure(let error): return error
        }
    }

    /// The manifest of seed 1 with `shapes`, `authored` and `id`, or its refusal.
    static func refusal(shapes: [SculptorBandShape], authored: [SculptorRecipe],
                        id: String = "sinewave-sculptor") -> SculptorCurriculumError? {
        refusal { () throws(SculptorCurriculumError) in
            _ = try Manifest(id: id, seed: 1, shapes: shapes, authored: authored)
        }
    }

    /// `shape` with other values (nil keeps the shape's own).
    static func reshaped(_ shape: SculptorBandShape, name: String? = nil, harmonics: ClosedRange<Int>? = nil,
                         dials: ClosedRange<Int>? = nil, amplitudeList: ClosedRange<Int>? = nil,
                         phaseList: ClosedRange<Int>? = nil, windows: ClosedRange<Int>? = nil,
                         voids: ClosedRange<Int>? = nil, halfWidth: ClosedRange<Int>? = nil,
                         ideas: Set<SculptorIdea>? = nil, moves: ClosedRange<Int>? = nil, slack: Int? = nil,
                         attempts: Int? = nil) -> SculptorBandShape {
        SculptorBandShape(name: name ?? shape.name, harmonics: harmonics ?? shape.harmonics,
                          negative: shape.negative, silence: shape.silence, dials: dials ?? shape.dials,
                          amplitudeList: amplitudeList ?? shape.amplitudeList,
                          phaseList: phaseList ?? shape.phaseList, windows: windows ?? shape.windows,
                          voids: voids ?? shape.voids, halfWidth: halfWidth ?? shape.halfWidth,
                          ideas: ideas ?? shape.ideas, moves: moves ?? shape.moves, slack: slack ?? shape.slack,
                          attempts: attempts ?? shape.attempts)
    }

    /// `recipe` with other parts (nil keeps the recipe's own).
    static func rebuilt(_ recipe: SculptorRecipe, harmonics: [Harmonic]? = nil, windows: [Box]? = nil,
                        voids: [Box]? = nil, target: LoopSetting? = nil, slack: Int? = nil,
                        idea: SculptorIdea?? = nil, note: String?? = nil) -> SculptorRecipe {
        SculptorRecipe(harmonics: harmonics ?? recipe.harmonics, windows: windows ?? recipe.windows,
                       voids: voids ?? recipe.voids, target: target ?? recipe.target, slack: slack ?? recipe.slack,
                       idea: idea ?? recipe.idea, note: note ?? recipe.note)
    }

    /// The recipe of `level` and `target` with `slack`, no idea and no note.
    static func recipe(of level: Level, target: LoopSetting, slack: Int) -> SculptorRecipe {
        SculptorRecipe(harmonics: level.harmonics, windows: level.windows, voids: level.voids, target: target,
                       slack: slack, idea: nil, note: nil)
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
    static func firstDrawn(_ shape: SculptorBandShape, seed: UInt64, index: Int) -> SculptorRecipe? {
        let levelSeed: UInt64 = SeedDerivation.derive(seed, index: UInt64(index))
        for attempt in 0..<max(0, shape.attempts) {
            var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(levelSeed, index: UInt64(attempt)))
            if let recipe = Compiler.generate(shape, random: &random) { return recipe }
        }
        return nil
    }

    // MARK: Exact images (research D6)

    /// One exact map of research D6: a quarter turn ((x, y) → (−y, x): every phase + 6), the reflection ((x, y) →
    /// (x, −y): (f, p) → (−f, −p)) and the renumbering by one sample (sample j becomes sample j + 1: every phase
    /// + f).
    enum ImageMap: String, CaseIterable {
        case quarterTurn
        case reflection
        case renumbering
    }

    /// `phase` on the ring of 24.
    static func wrapped(_ phase: Int) -> Int {
        ((phase % 24) + 24) % 24
    }

    /// The image of `phase` of a harmonic of `frequency` under `map`.
    static func mappedPhase(_ phase: Int, frequency: Int, map: ImageMap) -> Int {
        switch map {
        case .quarterTurn: wrapped(phase + 6)
        case .reflection: wrapped(-phase)
        case .renumbering: wrapped(phase + frequency)
        }
    }

    /// The image of `box` under `map` (renumbering moves no box).
    static func mappedBox(_ box: Box, map: ImageMap) -> Box {
        switch map {
        case .quarterTurn: Box(xLo: -box.yHi, xHi: -box.yLo, yLo: box.xLo, yHi: box.xHi)
        case .reflection: Box(xLo: box.xLo, xHi: box.xHi, yLo: -box.yHi, yHi: -box.yLo)
        case .renumbering: box
        }
    }

    /// Whether void `a` sorts before void `b` by (xLo, xHi, yLo, yHi).
    static func voidOrder(_ a: Box, _ b: Box) -> Bool {
        (a.xLo, a.xHi, a.yLo, a.yHi) < (b.xLo, b.xHi, b.yLo, b.yHi)
    }

    /// The image of `recipe` (and its target) under `map`: harmonics in the same order, allowed phases re-sorted,
    /// windows and voids in order (as SinewaveSculptorCompiler/images(_:) maps them); amplitudes unchanged.
    static func image(of recipe: SculptorRecipe, map: ImageMap) -> SculptorRecipe {
        var harmonics: [Harmonic] = []
        var phases: [Int] = []
        for index in 0..<recipe.harmonics.count {
            let harmonic: Harmonic = recipe.harmonics[index]
            let frequency: Int = harmonic.frequency
            var allowed: [Int] = []
            for phase in harmonic.allowedPhases { allowed.append(mappedPhase(phase, frequency: frequency, map: map)) }
            allowed.sort()
            let mappedFrequency: Int = map == .reflection ? -frequency : frequency
            harmonics.append(Harmonic(frequency: mappedFrequency, amplitude: harmonic.amplitude,
                                      allowedAmplitudes: harmonic.allowedAmplitudes,
                                      phase: mappedPhase(harmonic.phase, frequency: frequency, map: map),
                                      allowedPhases: allowed))
            phases.append(mappedPhase(recipe.target.phases[index], frequency: frequency, map: map))
        }
        var windows: [Box] = []
        for window in recipe.windows { windows.append(mappedBox(window, map: map)) }
        var voids: [Box] = []
        for void in recipe.voids { voids.append(mappedBox(void, map: map)) }
        let target: LoopSetting = LoopSetting(amplitudes: recipe.target.amplitudes, phases: phases)
        return SculptorRecipe(harmonics: harmonics, windows: windows, voids: voids, target: target,
                              slack: recipe.slack, idea: nil, note: nil)
    }

    /// Whether `twin` passes the authored check with nothing seen and is refused `duplicate` once `key` is seen.
    static func expectRefusedTwin(_ twin: SculptorRecipe, key: String, band: Int, label: String) {
        var fresh: Set<String> = []
        let accepted: SculptorCurriculumError? = refusal { () throws(SculptorCurriculumError) in
            _ = try Compiler.checkAuthored(twin, index: 0, band: band, seen: &fresh)
        }
        #expect(accepted == nil, "\(label): \(String(describing: accepted))")
        var seen: Set<String> = [key]
        let refused: SculptorCurriculumError? = refusal { () throws(SculptorCurriculumError) in
            _ = try Compiler.checkAuthored(twin, index: 0, band: band, seen: &seen)
        }
        #expect(refused == .recipe(index: 0, reason: "duplicate"), "\(label)")
        #expect(refused?.reasonCode == "r3-g11.curriculum", "\(label)")
    }

    // MARK: Standard manifest

    @Test func standardManifestShape() {
        let standard: Manifest = Manifest.standard
        #expect(standard.id == "sinewave-sculptor")
        #expect(standard.seed == Manifest.standardSeed)
        // Research D5: the first-row seed or one of the next 8 in ascending order.
        #expect(standard.seed >= Self.firstSeedCandidate && standard.seed <= Self.firstSeedCandidate + 8,
                "seed \(CurriculumText.seedHex(standard.seed))")
        #expect(CurriculumText.seedHex(Self.firstSeedCandidate) == "0000621364d4137a")
        #expect(Curriculum.schema == 1)
        #expect(Curriculum.resourceName == "SinewaveSculptorCurriculum")
        #expect(Manifest.perBand == 20)
        #expect(Manifest.authoredPerBand == 2)
        #expect(Manifest.bandCount == 5)
        #expect(Manifest.maxNoteLength == 80)
        #expect(Manifest.maxIDLength == 64)
        #expect(standard.shapes.count == 5)
        #expect(standard.authored.count == 10)
        // The spec's band table (data-model.md).
        let names: [String] = ["first-dial", "voids", "counter-rotation", "window-chains", "five-harmonics"]
        let harmonics: [ClosedRange<Int>] = [2...2, 2...3, 3...3, 3...3, 4...5]
        let negative: [Bool] = [false, false, true, true, true]
        let silence: [Bool] = [false, false, true, true, true]
        let dials: [ClosedRange<Int>] = [1...1, 2...2, 2...2, 3...3, 3...4]
        let amplitudeList: [ClosedRange<Int>] = [2...4, 2...4, 2...4, 3...5, 3...5]
        let phaseList: [ClosedRange<Int>] = [3...6, 3...6, 3...8, 4...8, 4...8]
        let windows: [ClosedRange<Int>] = [2...3, 2...4, 3...4, 3...6, 4...8]
        let voids: [ClosedRange<Int>] = [0...0, 0...2, 0...3, 0...3, 0...4]
        let halfWidth: [ClosedRange<Int>] = [6...16, 10...28, 10...28, 8...24, 8...24]
        let moves: [ClosedRange<Int>] = [1...3, 2...5, 3...7, 4...9, 6...12]
        let slack: [Int] = [4, 3, 3, 2, 2]
        for band in 0..<standard.shapes.count {
            let shape: SculptorBandShape = standard.shapes[band]
            #expect(shape.name == names[band], "band \(band)")
            #expect(shape.harmonics == harmonics[band], "band \(band)")
            #expect(shape.negative == negative[band], "band \(band)")
            #expect(shape.silence == silence[band], "band \(band)")
            #expect(shape.dials == dials[band], "band \(band)")
            #expect(shape.amplitudeList == amplitudeList[band], "band \(band)")
            #expect(shape.phaseList == phaseList[band], "band \(band)")
            #expect(shape.windows == windows[band], "band \(band)")
            #expect(shape.voids == voids[band], "band \(band)")
            #expect(shape.halfWidth == halfWidth[band], "band \(band)")
            #expect(shape.moves == moves[band], "band \(band)")
            #expect(shape.slack == slack[band], "band \(band)")
            #expect(shape.attempts >= 1 && shape.attempts <= 10_000, "band \(band)")
            // A band's ideas are exactly those introduced in it or earlier; never `practice`.
            var expected: Set<SculptorIdea> = []
            for (idea, introduced) in Self.introductionBand where introduced <= band { expected.insert(idea) }
            #expect(shape.ideas == expected, "band \(band)")
        }
        var ideas: [SculptorIdea?] = []
        for recipe in standard.authored { ideas.append(recipe.idea) }
        let expectedIdeas: [SculptorIdea?] = Self.authoredIdeas
        #expect(ideas == expectedIdeas)
        for index in 0..<standard.authored.count {
            let recipe: SculptorRecipe = standard.authored[index]
            let note: String = recipe.note ?? ""
            #expect(!note.isEmpty && note.count <= Manifest.maxNoteLength, "\(note)")
            #expect(recipe.target.amplitudes.count == recipe.harmonics.count, "authored \(index)")
            #expect(recipe.target.phases.count == recipe.harmonics.count, "authored \(index)")
            for position in 0..<recipe.harmonics.count {
                let harmonic: Harmonic = recipe.harmonics[position]
                if !harmonic.isAmplitudeAdjustable {
                    #expect(recipe.target.amplitudes[position] == harmonic.amplitude, "authored \(index) \(position)")
                }
                if !harmonic.isPhaseAdjustable {
                    #expect(recipe.target.phases[position] == harmonic.phase, "authored \(index) \(position)")
                }
            }
            var sorted: [Box] = recipe.voids
            sorted.sort(by: Self.voidOrder)
            #expect(sorted == recipe.voids, "authored \(index) voids not sorted")
            #expect(recipe.start != recipe.target, "authored \(index)")
            #expect((0...10).contains(recipe.slack), "authored \(index)")
        }
    }

    // MARK: Authored recipes (research D9; T-R03G1103-019)

    @Test(arguments: 0..<10) func authoredRecipePassesTheChecks(index: Int) throws {
        let recipe: SculptorRecipe = Manifest.standard.authored[index]
        let band: Int = index / Manifest.authoredPerBand
        let catalogIndex: Int = Self.bandStart(band) + index % Manifest.authoredPerBand
        #expect(recipe.idea == Self.authoredIdeas[index], "authored \(index)")
        let level: Level = try Compiler.level(from: recipe, id: Self.levelID(catalogIndex), budget: Self.budgetCap)
        #expect(level.startSetting == recipe.start, "authored \(index)")
        #expect(level.settingCount <= Self.bruteForceCap, "authored \(index) settings \(level.settingCount)")
        #expect(level.reach <= Level.maxReach, "authored \(index)")
        let accepted: Result<SculptorWitness, CurriculumRejection> = Compiler.accept(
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
        let solutions: [LoopSetting] = Self.bruteForce(level)
        let expected: [LoopSetting] = [recipe.target]
        #expect(solutions == expected, "authored \(index)")
        print("PROBE curriculum-authored \(index) moves \(witness.moveCount) settings \(level.settingCount) "
              + "work \(witness.work) certificate \(certificate.entries.count)")

        let used: Set<SculptorIdea> = Compiler.ideas(level)
        #expect(!used.contains(.practice), "authored \(index)")
        if let idea = recipe.idea, idea != .practice {
            #expect(used.contains(idea), "authored \(index) does not use \(idea): \(used)")
        }
        for idea in used {
            let introduced: Int = Self.introductionBand[idea] ?? Int.max
            #expect(introduced <= band, "authored \(index) uses \(idea) before band \(introduced)")
        }
    }

    // MARK: Catalog (SC-001; T-R03G1103-010)

    @Test func catalogShapeAndIDs() throws {
        guard Self.compilesBands else { return }
        let catalog: Curriculum = try Self.freshCatalog()
        #expect(catalog.id == "sinewave-sculptor")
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
        #expect(Self.levelID(0) == "ss-001")
        #expect(Self.levelID(99) == "ss-100")
        var rejected: Int = 0
        for (_, count) in catalog.rejections { rejected += count }
        print("PROBE curriculum-rejections \(rejected) \(catalog.rejections)")
    }

    /// SC-R03G1103-001, 002: the solver re-finds the stored witness with one solution and a certificate re-checked
    /// to 1; the witness verifies and replays through the public play with a commit; the contrast breaks the loop.
    @Test(arguments: 0..<100) func uniqueCertifiedAnswerAndWitness(index: Int) throws {
        guard Self.compilesBands else { return }
        let entry: Entry = try Self.freshEntry(index)
        let level: Level = entry.level
        let id: String = level.id
        #expect(entry.index == index, "\(id)")

        let result: SculptorSolverResult = try SinewaveSculptorSolver.solve(level, start: nil,
                                                                            budget: Compiler.workBudget)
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
        #expect(!solved.contradictsFlag, "\(id)")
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
        let actions: [SinewaveSculptorAction] = Replay.actions(for: Self.witness(entry))
        #expect(actions.count == entry.moveCount + 1, "\(id)")
        for action in actions {
            if case .failure(let rejection) = play.apply(action) {
                Issue.record("\(id) refuses \(action): \(rejection)")
            }
        }
        #expect(play.outcome == .solved, "\(id)")
        #expect(play.setting == entry.target, "\(id)")
        #expect(play.moves == entry.moveCount, "\(id)")

        let contrast: SculptorContrast = try #require(entry.contrast, "\(id) has no contrast")
        let puzzle: Puzzle = Puzzle(level: level)
        let moved: LoopSetting = try #require(puzzle.apply(contrast.move, to: entry.target), "\(id)")
        let judgement: LoopJudgement = Loop.physicalJudge(level, moved)
        #expect(judgement != .solved, "\(id)")
        #expect(judgement == contrast.reason, "\(id)")
    }

    // MARK: Uniqueness (SC-002, SC-003; T-R03G1103-017)

    /// The brute force with the public physical judgement and `PuzzleValidator.certify` agree with count 1 on every
    /// level (at most 4,096 settings by the band table).
    @Test(arguments: 0..<100) func bruteForceAndCertify(index: Int) throws {
        guard Self.compilesBands else { return }
        let entry: Entry = try Self.freshEntry(index)
        let level: Level = entry.level
        #expect(level.settingCount <= Self.bruteForceCap, "\(level.id) settings \(level.settingCount)")
        guard level.settingCount <= Self.bruteForceCap else { return }

        let solutions: [LoopSetting] = Self.bruteForce(level)
        let expected: [LoopSetting] = [entry.target]
        #expect(solutions == expected, "\(level.id): solving settings \(solutions)")

        // Every board lies within the largest distance of the start, so this depth covers every board.
        let puzzle: Puzzle = Puzzle(level: level)
        let depth: Int = max(1, Self.largestDistance(level))
        let branching: Int = max(1, 2 * Loop.variables(level).count)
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
        var withVoids: Int = 0
        for entry in catalog.entries {
            fingerprints.insert(entry.level.fingerprint)
            keys.insert(Compiler.geometryKey(entry.level))
            largest = max(largest, entry.level.settingCount)
            if !entry.level.voids.isEmpty { withVoids += 1 }
        }
        #expect(fingerprints.count == catalog.entries.count)
        #expect(keys.count == catalog.entries.count)
        print("PROBE curriculum-largest-space \(largest)")
        print("PROBE curriculum-levels-with-voids \(withVoids)")
    }

    /// SC-R03G1103-003: a void-reordered copy (the first catalog level with two or more voids) and the quarter-turned,
    /// reflected and renumbered images of the first generated level of each band share the level's geometry key, pass
    /// the authored check on their own and are refused `duplicate` by the seen check once the key is known. Each twin
    /// is checked against the last band, where every idea is taught (a reflection makes every frequency negative), so
    /// only the key decides.
    @Test func copiesShareTheKeyAndAreRefused() throws {
        guard Self.compilesBands else { return }
        let catalog: Curriculum = try Self.freshCatalog()
        let lastBand: Int = Manifest.bandCount - 1

        var reorderedFound: Bool = false
        for entry in catalog.entries where !reorderedFound && entry.level.voids.count >= 2 {
            reorderedFound = true
            let level: Level = entry.level
            let key: String = Compiler.geometryKey(level)
            var twin: SculptorRecipe = Self.recipe(of: level, target: entry.target, slack: Self.slack(of: entry))
            twin = Self.rebuilt(twin, voids: Array(level.voids.reversed()))
            let built: Level = try Compiler.level(from: twin, id: level.id, budget: level.budget)
            #expect(built.fingerprint != level.fingerprint, "\(level.id)")
            #expect(Compiler.geometryKey(built) == key, "\(level.id)")
            #expect(Loop.judge(built, twin.target) == .solved, "\(level.id)")
            print("PROBE curriculum-twin-reordered \(level.id)")
            Self.expectRefusedTwin(twin, key: key, band: lastBand, label: "void-reordered copy of \(level.id)")
        }
        #expect(reorderedFound, "no catalog level with two voids")

        for band in 0..<Manifest.bandCount {
            let entry: Entry = catalog.entries[Self.bandStart(band) + Manifest.authoredPerBand]
            let level: Level = entry.level
            let key: String = Compiler.geometryKey(level)
            let original: SculptorRecipe = Self.recipe(of: level, target: entry.target, slack: Self.slack(of: entry))
            var imageFingerprints: Set<String> = []
            for image in Compiler.images(level) { imageFingerprints.insert(image.fingerprint) }
            for map in ImageMap.allCases {
                let label: String = "\(map.rawValue) copy of \(level.id)"
                let twin: SculptorRecipe = Self.image(of: original, map: map)
                let built: Level = try Compiler.level(from: twin, id: level.id, budget: level.budget)
                #expect(built.fingerprint != level.fingerprint, "\(label)")
                #expect(imageFingerprints.contains(built.fingerprint), "\(label) is not among the 192 images")
                #expect(Compiler.geometryKey(built) == key, "\(label)")
                #expect(Loop.judge(built, twin.target) == .solved, "\(label)")
                let solutions: [LoopSetting] = Self.bruteForce(built)
                let expected: [LoopSetting] = [twin.target]
                #expect(solutions == expected, "\(label)")
                Self.expectRefusedTwin(twin, key: key, band: lastBand, label: label)
            }
        }
    }

    // MARK: Variety (FR-011; T-R03G1103-010)

    @Test func varietyFromThePlanner() throws {
        guard Self.compilesBands else { return }
        let catalog: Curriculum = try Self.freshCatalog()
        let spec: VarietySpec = Compiler.varietySpec
        #expect(spec.scope == "r03-g11")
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

    // MARK: Digest and resource (SC-004; T-R03G1103-013)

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
            var amplitudes: [String] = []
            for value in entry.target.amplitudes { amplitudes.append(String(value)) }
            var phases: [String] = []
            for value in entry.target.phases { phases.append(String(value)) }
            text += "\(entry.level.fingerprint) \(entry.moveCount) a=" + amplitudes.joined(separator: ",") + ";p="
                + phases.joined(separator: ",") + "\n"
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
        let shape: SculptorBandShape = standard.shapes[band]
        let first: SculptorRecipe? = Self.firstDrawn(shape, seed: standard.seed, index: index)
        let second: SculptorRecipe? = Self.firstDrawn(shape, seed: other.seed, index: index)
        #expect(first != nil && second != nil, "band \(band)")
        #expect(first != second, "band \(band): another seed draws the same first recipe")
        for position in 0..<Manifest.authoredPerBand {
            let catalogIndex: Int = Self.bandStart(band) + position
            let mine: SculptorRecipe = standard.authored[band * Manifest.authoredPerBand + position]
            let theirs: SculptorRecipe = other.authored[band * Manifest.authoredPerBand + position]
            let id: String = Self.levelID(catalogIndex)
            let built: Level = try Compiler.level(from: mine, id: id, budget: Self.budgetCap)
            let rebuilt: Level = try Compiler.level(from: theirs, id: id, budget: Self.budgetCap)
            #expect(rebuilt == built, "\(id)")
        }
    }

    // MARK: Teaching (SC-005, SC-006; T-R03G1103-019)

    @Test func authoredLevelsOpenEachBand() throws {
        guard Self.compilesBands else { return }
        let catalog: Curriculum = try Self.freshCatalog()
        let authored: [SculptorRecipe] = Manifest.standard.authored
        for band in 0..<Manifest.bandCount {
            for position in 0..<Manifest.perBand {
                let entry: Entry = catalog.entries[Self.bandStart(band) + position]
                guard position < Manifest.authoredPerBand else {
                    #expect(entry.idea == nil && entry.note == nil, "\(entry.level.id)")
                    #expect(!entry.authored, "\(entry.level.id)")
                    continue
                }
                let recipe: SculptorRecipe = authored[band * Manifest.authoredPerBand + position]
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
        for idea in SculptorIdea.allCases where idea != .practice {
            #expect(Compiler.introduction(of: idea) == Self.introductionBand[idea], "\(idea)")
        }
        guard Self.compilesBands else { return }
        let catalog: Curriculum = try Self.freshCatalog()
        for index in 0..<Self.authoredIdeas.count {
            let catalogIndex: Int = Self.bandStart(index / Manifest.authoredPerBand) + index % Manifest.authoredPerBand
            #expect(catalog.entries[catalogIndex].idea == Self.authoredIdeas[index], "authored \(index)")
        }
        for entry in catalog.entries {
            let used: Set<SculptorIdea> = Compiler.ideas(entry.level)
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
            let shape: SculptorBandShape = Manifest.standard.shapes[band]
            for value in moves { #expect(shape.moves.contains(value), "band \(band) moves \(value)") }
            medians.append(Self.median(moves))
        }
        print("PROBE curriculum-band-medians \(medians)")
        for band in 1..<medians.count {
            #expect(medians[band - 1] < medians[band], "medians \(medians)")
        }
    }

    // MARK: Refusals and exhaustion (SC-007; T-R03G1103-021)

    @Test func manifestRefusalsCarryTheReasonCode() throws {
        let standard: Manifest = Manifest.standard
        let shapes: [SculptorBandShape] = standard.shapes
        let authored: [SculptorRecipe] = standard.authored
        var shapes4: [SculptorBandShape] = shapes
        shapes4.removeLast()
        var authored9: [SculptorRecipe] = authored
        authored9.removeLast()

        // Shape refusals, one per field and bound, in the check order.
        var shapeCases: [(Int, SculptorBandShape, String)] = []
        shapeCases.append((0, Self.reshaped(shapes[0], name: ""), "name"))
        shapeCases.append((0, Self.reshaped(shapes[0], name: String(repeating: "b", count: 33)), "name"))
        shapeCases.append((0, Self.reshaped(shapes[0], harmonics: 1...2), "harmonics"))
        shapeCases.append((4, Self.reshaped(shapes[4], harmonics: 4...7), "harmonics"))
        shapeCases.append((1, Self.reshaped(shapes[1], dials: 0...2), "dials"))
        shapeCases.append((4, Self.reshaped(shapes[4], dials: 3...13), "dials"))
        shapeCases.append((2, Self.reshaped(shapes[2], amplitudeList: 1...4), "amplitudeList"))
        shapeCases.append((2, Self.reshaped(shapes[2], amplitudeList: 2...10), "amplitudeList"))
        shapeCases.append((2, Self.reshaped(shapes[2], phaseList: 1...8), "phaseList"))
        shapeCases.append((2, Self.reshaped(shapes[2], phaseList: 3...9), "phaseList"))
        shapeCases.append((3, Self.reshaped(shapes[3], windows: 0...6), "windows"))
        shapeCases.append((3, Self.reshaped(shapes[3], windows: 3...9), "windows"))
        shapeCases.append((3, Self.reshaped(shapes[3], voids: -1...3), "voids"))
        shapeCases.append((3, Self.reshaped(shapes[3], voids: 0...9), "voids"))
        shapeCases.append((3, Self.reshaped(shapes[3], halfWidth: -1...24), "halfWidth"))
        shapeCases.append((3, Self.reshaped(shapes[3], halfWidth: 8...65), "halfWidth"))
        var practising: Set<SculptorIdea> = shapes[1].ideas
        practising.insert(.practice)
        shapeCases.append((1, Self.reshaped(shapes[1], ideas: practising), "ideas"))
        shapeCases.append((3, Self.reshaped(shapes[3], moves: 0...3), "moves"))
        shapeCases.append((3, Self.reshaped(shapes[3], moves: 4...33), "moves"))
        shapeCases.append((4, Self.reshaped(shapes[4], slack: 11), "slack"))
        shapeCases.append((4, Self.reshaped(shapes[4], slack: -1), "slack"))
        shapeCases.append((0, Self.reshaped(shapes[0], attempts: 0), "attempts"))
        shapeCases.append((4, Self.reshaped(shapes[4], attempts: 10_001), "attempts"))

        // Recipe refusals, generic over the authored recipes (no value of agent E's recipes is assumed).
        var recipeCases: [(Int, SculptorRecipe, String)] = []
        // Every largest amplitude raised to 8 on a recipe of 3 or more harmonics: reach ≥ 24 > 16.
        let wide: Int = try #require(authored.firstIndex { (recipe: SculptorRecipe) -> Bool in
            recipe.harmonics.count >= 3
        })
        recipeCases.append((wide, Self.rebuilt(authored[wide], harmonics: Self.widened(authored[wide])),
                            "r3-g11.reach"))
        var zeroFrequency: [Harmonic] = authored[1].harmonics
        let first: Harmonic = zeroFrequency[0]
        zeroFrequency[0] = Harmonic(frequency: 0, amplitude: first.amplitude,
                                    allowedAmplitudes: first.allowedAmplitudes, phase: first.phase,
                                    allowedPhases: first.allowedPhases)
        recipeCases.append((1, Self.rebuilt(authored[1], harmonics: zeroFrequency), "r3-g11.frequency"))
        recipeCases.append((2, Self.rebuilt(authored[2], windows: []), "r3-g11.windowCount"))
        var badVoids: [Box] = authored[3].voids
        badVoids.append(Box(xLo: 1, xHi: 0, yLo: 0, yHi: 0))
        recipeCases.append((3, Self.rebuilt(authored[3], voids: badVoids), "r3-g11.void"))
        // The start never solves a catalog level (one solving setting, the target, which differs from the start).
        recipeCases.append((4, Self.rebuilt(authored[4], target: authored[4].start), "target"))
        var offBoard: LoopSetting = authored[4].target
        offBoard.amplitudes.append(offBoard.amplitudes.last ?? 1)
        recipeCases.append((4, Self.rebuilt(authored[4], target: offBoard), "target"))
        let emptyTarget: LoopSetting = LoopSetting(amplitudes: [], phases: [])
        recipeCases.append((5, Self.rebuilt(authored[5], target: emptyTarget), "target"))
        recipeCases.append((5, Self.rebuilt(authored[5], harmonics: Self.harmonicsAtTarget(authored[5])), "start"))
        recipeCases.append((6, Self.rebuilt(authored[6], slack: 11), "slack"))
        recipeCases.append((6, Self.rebuilt(authored[6], slack: -1), "slack"))
        let missingIdea: SculptorIdea? = nil
        recipeCases.append((7, Self.rebuilt(authored[7], idea: .some(missingIdea)), "idea"))
        let tooLong: String? = String(repeating: "n", count: 81)
        recipeCases.append((8, Self.rebuilt(authored[8], note: .some(tooLong)), "note"))
        let empty: String? = ""
        recipeCases.append((9, Self.rebuilt(authored[9], note: .some(empty)), "note"))
        let missingNote: String? = nil
        recipeCases.append((0, Self.rebuilt(authored[0], note: .some(missingNote)), "note"))

        var cases: [(SculptorCurriculumError?, SculptorCurriculumError)] = []
        cases.append((Self.refusal(shapes: shapes, authored: authored, id: "Sinewave_Sculptor"), .manifest("id")))
        cases.append((Self.refusal(shapes: shapes, authored: authored, id: ""), .manifest("id")))
        cases.append((Self.refusal(shapes: shapes, authored: authored, id: String(repeating: "s", count: 65)),
                      .manifest("id")))
        cases.append((Self.refusal(shapes: shapes4, authored: authored), .manifest("shapes")))
        cases.append((Self.refusal(shapes: shapes, authored: authored9), .manifest("authored")))
        for (band, shape, reason) in shapeCases {
            var list: [SculptorBandShape] = shapes
            list[band] = shape
            cases.append((Self.refusal(shapes: list, authored: authored), .shape(band: band, reason: reason)))
        }
        for (index, recipe, reason) in recipeCases {
            var list: [SculptorRecipe] = authored
            list[index] = recipe
            cases.append((Self.refusal(shapes: shapes, authored: list), .recipe(index: index, reason: reason)))
        }
        // The id is checked before the shapes, the shape count before the recipe count, the shapes before the
        // recipes, an earlier band before a later one, an earlier recipe before a later one.
        var both: [SculptorBandShape] = shapes
        both[4] = Self.reshaped(shapes[4], slack: 11)
        var bothRecipes: [SculptorRecipe] = authored
        bothRecipes[0] = Self.rebuilt(authored[0], slack: 11)
        bothRecipes[9] = Self.rebuilt(authored[9], windows: [])
        cases.append((Self.refusal(shapes: both, authored: bothRecipes, id: "Sculptor"), .manifest("id")))
        cases.append((Self.refusal(shapes: shapes4, authored: authored9), .manifest("shapes")))
        cases.append((Self.refusal(shapes: both, authored: bothRecipes), .shape(band: 4, reason: "slack")))
        both[1] = Self.reshaped(shapes[1], attempts: 10_001)
        cases.append((Self.refusal(shapes: both, authored: bothRecipes), .shape(band: 1, reason: "attempts")))
        cases.append((Self.refusal(shapes: shapes, authored: bothRecipes), .recipe(index: 0, reason: "slack")))
        // Within one shape the earlier field is named first (moves before slack before attempts).
        let many: SculptorBandShape = Self.reshaped(shapes[2], moves: 0...3, slack: 11, attempts: 10_001)
        var manyList: [SculptorBandShape] = shapes
        manyList[2] = many
        cases.append((Self.refusal(shapes: manyList, authored: authored), .shape(band: 2, reason: "moves")))

        #expect(cases.count >= 6)
        for (found, expected) in cases {
            #expect(found == expected)
            #expect(found?.reasonCode == "r3-g11.curriculum")
        }
        #expect(Self.refusal(shapes: shapes, authored: authored) == nil)
        #expect(Self.refusal(shapes: shapes, authored: authored, id: String(repeating: "s", count: 64)) == nil)
    }

    /// `recipe`'s harmonics with 8 added to every allowed amplitude list (sorted; start values kept).
    static func widened(_ recipe: SculptorRecipe) -> [Harmonic] {
        var list: [Harmonic] = []
        for harmonic in recipe.harmonics {
            var allowed: Set<Int> = Set(harmonic.allowedAmplitudes)
            allowed.insert(8)
            list.append(Harmonic(frequency: harmonic.frequency, amplitude: harmonic.amplitude,
                                 allowedAmplitudes: allowed.sorted(), phase: harmonic.phase,
                                 allowedPhases: harmonic.allowedPhases))
        }
        return list
    }

    /// `recipe`'s harmonics with every start amplitude and phase set to the target's.
    static func harmonicsAtTarget(_ recipe: SculptorRecipe) -> [Harmonic] {
        var list: [Harmonic] = []
        for index in 0..<recipe.harmonics.count {
            let harmonic: Harmonic = recipe.harmonics[index]
            list.append(Harmonic(frequency: harmonic.frequency, amplitude: recipe.target.amplitudes[index],
                                 allowedAmplitudes: harmonic.allowedAmplitudes, phase: recipe.target.phases[index],
                                 allowedPhases: harmonic.allowedPhases))
        }
        return list
    }

    @Test func oneAttemptBandIsExhausted() throws {
        let standard: Manifest = Manifest.standard
        var shapes: [SculptorBandShape] = standard.shapes
        // One dial of at most 4 amplitudes or 6 phases: at most 3 steps from any target, so no start lies 25 … 30
        // steps away.
        shapes[0] = Self.reshaped(shapes[0], moves: 25...30, attempts: 1)
        let manifest: Manifest = try Manifest(id: standard.id, seed: standard.seed, shapes: shapes,
                                              authored: standard.authored)
        let found: SculptorCurriculumError? = Self.refusal { () throws(SculptorCurriculumError) in
            _ = try Compiler.compileBand(manifest, band: 0)
        }
        #expect(found?.reasonCode == "r3-g11.curriculum")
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
        let whole: SculptorCurriculumError? = Self.refusal { () throws(SculptorCurriculumError) in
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
        var inputs: [(Data, SculptorCurriculumError)] = []
        inputs.append((schemaTwo, .schema(2)))
        inputs.append((tampered, .digest))
        inputs.append((shortSeed, .resource))
        inputs.append((upperSeed, .resource))
        inputs.append((malformed, .resource))
        inputs.append((placeholder, .resource))
        for (data, expected) in inputs {
            let found: SculptorCurriculumError? = Self.refusal { () throws(SculptorCurriculumError) in
                _ = try Curriculum.decode(data)
            }
            #expect(found == expected)
            #expect(found?.reasonCode == "r3-g11.curriculum")
        }
        let accepted: SculptorCurriculumError? = Self.refusal { () throws(SculptorCurriculumError) in
            _ = try Curriculum.decode(empty.encoded())
        }
        #expect(accepted == nil)
    }

    /// A stored entry whose level is noncanonical or out of range, whose move row names no dial of the level or is
    /// malformed, whose move count, contrast text, idea, world or tier is wrong, or whose witness does not verify is
    /// refused as `resource`; a tampered digest as `digest`. The entry is the first of the fresh band 0 (an authored
    /// level with idea, note and contrast).
    @Test func malformedStoredEntriesAreRefused() throws {
        guard Self.compilesBands else { return }
        let entry: Entry = try Self.freshEntry(0)
        let single: Curriculum = Curriculum(id: Manifest.standard.id, seed: Manifest.standard.seed, entries: [entry],
                                            rejections: [:])
        let text: String = String(decoding: single.encoded(), as: UTF8.self)
        var bad: [String] = []

        let move: SinewaveSculptorPuzzle.Move = try #require(entry.moves.first)
        let control: String = move.dial.controlID
        let row: String = "\"moves\":[[\"\(control)\",\(move.direction)]"
        #expect(text.contains(row))
        let absent: String = "harmonic\(entry.level.harmonics.count).amplitude"
        bad.append(text.replacingOccurrences(of: row, with: "\"moves\":[[\"\(absent)\",\(move.direction)]"))
        bad.append(text.replacingOccurrences(of: row, with: "\"moves\":[[\"harmonic0.colour\",\(move.direction)]"))
        bad.append(text.replacingOccurrences(of: row, with: "\"moves\":[[\"\(control)0\",\(move.direction)]"))
        bad.append(text.replacingOccurrences(of: row, with: "\"moves\":[[\"\(control)\",2]"))
        bad.append(text.replacingOccurrences(of: row, with: "\"moves\":[[\"\(control)\",0]"))
        bad.append(text.replacingOccurrences(of: row, with: "\"moves\":[[\"\(control)\"]"))
        bad.append(text.replacingOccurrences(of: row, with: "\"moves\":[[\"\(control)\",\(move.direction),0]"))
        // A fixed dial of the level (one allowed value) parses but is no variable of the level.
        let variables: [LoopDial] = Loop.variables(entry.level)
        var fixed: String? = nil
        for index in 0..<entry.level.harmonics.count where fixed == nil {
            let pair: [LoopDial] = [.amplitude(harmonic: index), .phase(harmonic: index)]
            for dial in pair where fixed == nil && !variables.contains(dial) { fixed = dial.controlID }
        }
        if let fixed {
            bad.append(text.replacingOccurrences(of: row, with: "\"moves\":[[\"\(fixed)\",\(move.direction)]"))
        }

        let count: String = "\"moveCount\":\(entry.moveCount),"
        #expect(text.contains(count))
        bad.append(text.replacingOccurrences(of: count, with: "\"moveCount\":\(entry.moveCount + 1),"))

        let idea: String = "\"idea\":\"" + (entry.idea?.rawValue ?? "") + "\""
        #expect(text.contains(idea))
        bad.append(text.replacingOccurrences(of: idea, with: "\"idea\":\"spirals\""))

        let contrast: SculptorContrast = try #require(entry.contrast)
        let reason: String = "\"reason\":\"" + contrast.reason.canonicalText + "\""
        #expect(text.contains(reason))
        bad.append(text.replacingOccurrences(of: reason, with: "\"reason\":\"solved\""))
        bad.append(text.replacingOccurrences(of: reason, with: "\"reason\":\"impossible\""))
        bad.append(text.replacingOccurrences(of: reason, with: "\"reason\":\"missedWindow:01\""))
        bad.append(text.replacingOccurrences(of: reason, with: "\"reason\":\"voidTouched:0,-1\""))

        // A witness that does not verify: the stored target replaced by the start (which does not solve).
        let start: LoopSetting = entry.level.startSetting
        let target: String = Self.settingText(entry.target)
        #expect(text.contains(target))
        bad.append(text.replacingOccurrences(of: target, with: Self.settingText(start)))

        // World and tier: the world is the entry's last key, the tier sits before `variety`.
        let world: String = "\"world\":\(entry.world)}"
        #expect(text.contains(world))
        bad.append(text.replacingOccurrences(of: world, with: "\"world\":\(entry.world + 1)}"))
        let tier: String = "\"tier\":\(entry.tier),"
        #expect(text.contains(tier))
        bad.append(text.replacingOccurrences(of: tier, with: "\"tier\":\(entry.tier + 1),"))

        // A level object with an unknown key re-encodes to bytes the level decoder calls noncanonical.
        let levelStart: String = "\"level\":{\"budget\":\(entry.level.budget),"
        #expect(text.contains(levelStart))
        bad.append(text.replacingOccurrences(of: levelStart, with: "\"level\":{\"aaa\":0,\"budget\":"
                                                + "\(entry.level.budget),"))
        // A budget of 0 is refused by the level rules.
        bad.append(text.replacingOccurrences(of: levelStart, with: "\"level\":{\"budget\":0,"))

        for corrupted in bad {
            #expect(corrupted != text)
            // The entry checks run before the digest check, so each corruption is refused as `resource`.
            let found: SculptorCurriculumError? = Self.refusal { () throws(SculptorCurriculumError) in
                _ = try Curriculum.decode(Data(corrupted.utf8))
            }
            #expect(found == .resource, "\(String(describing: found))")
            #expect(found?.reasonCode == "r3-g11.curriculum")
        }
        let zeros: String = String(repeating: "0", count: 64)
        let tampered: String = text.replacingOccurrences(of: single.digest, with: zeros)
        let digestRefusal: SculptorCurriculumError? = Self.refusal { () throws(SculptorCurriculumError) in
            _ = try Curriculum.decode(Data(tampered.utf8))
        }
        #expect(digestRefusal == .digest)
        let intact: SculptorCurriculumError? = Self.refusal { () throws(SculptorCurriculumError) in
            _ = try Curriculum.decode(Data(text.utf8))
        }
        #expect(intact == nil)
    }

    /// The stored text of an entry's target: `"target":{"amplitudes":[…],"phases":[…]}`.
    static func settingText(_ setting: LoopSetting) -> String {
        "\"target\":{\"amplitudes\":[" + CurriculumText.joined(setting.amplitudes) + "],\"phases\":["
            + CurriculumText.joined(setting.phases) + "]}"
    }

    @Test func storedTextRoundTrips() {
        var dials: [LoopDial] = []
        dials.append(.amplitude(harmonic: 0))
        dials.append(.phase(harmonic: 1))
        dials.append(.amplitude(harmonic: 4))
        dials.append(.phase(harmonic: 5))
        for dial in dials {
            for direction in [1, -1] {
                #expect(Curriculum.move(control: dial.controlID, direction: direction, dials: dials)
                        == SinewaveSculptorPuzzle.Move(dial: dial, direction: direction))
            }
        }
        // A control that parses but names no dial of the list.
        #expect(Curriculum.move(control: "harmonic0.phase", direction: 1, dials: dials) == nil)
        #expect(Curriculum.move(control: "harmonic1.amplitude", direction: 1, dials: dials) == nil)
        let badControls: [String] = ["", "harmonic", "harmonic0", "harmonic.amplitude", "harmonic01.amplitude",
                                     "harmonic-1.amplitude", "Harmonic0.amplitude", "harmonic0.colour",
                                     "harmonic0.amplitude.1", "wall0.position"]
        for text in badControls {
            #expect(Curriculum.move(control: text, direction: 1, dials: dials) == nil, "\(text)")
        }
        #expect(Curriculum.move(control: "harmonic0.amplitude", direction: 0, dials: dials) == nil)
        #expect(Curriculum.move(control: "harmonic0.amplitude", direction: 2, dials: dials) == nil)
        #expect(Curriculum.move(control: "harmonic1.phase", direction: -2, dials: dials) == nil)

        var judgements: [LoopJudgement] = []
        judgements.append(.missedWindow(window: 0))
        judgements.append(.missedWindow(window: 7))
        judgements.append(.voidTouched(void: 0, edge: 0))
        judgements.append(.voidTouched(void: 3, edge: 13))
        judgements.append(.voidTouched(void: 7, edge: 23))
        for judgement in judgements {
            #expect(Curriculum.judgement(text: judgement.canonicalText) == judgement, "\(judgement.canonicalText)")
        }
        let badJudgements: [String] = [
            "", "solved", "impossible", "missedWindow", "missedWindow:", "missedWindow:01", "missedWindow:-1",
            "missedWindow:+1", "missedWindow:1,2", "MissedWindow:1", "voidTouched:0", "voidTouched:0,",
            "voidTouched:0,1,2", "voidTouched:00,1", "voidTouched:0,-1", "voidTouched:0:1", "voidTouched:,1",
        ]
        for text in badJudgements { #expect(Curriculum.judgement(text: text) == nil, "\(text)") }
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
            let decoded: Result<Curriculum, SculptorCurriculumError> = Result { () throws(SculptorCurriculumError) in
                try Curriculum.decode(catalog.encoded())
            }
            #expect((try? decoded.get()) == catalog)
        }
    }
}
