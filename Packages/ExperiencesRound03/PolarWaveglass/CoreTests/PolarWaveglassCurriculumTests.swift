// PolarWaveglassCurriculumTests — feature R03-G09-03 T-R03G0903-011, 014, 018, 020, 022 (agent C)
// (FR-R03G0903-001 … 012; SC-R03G0903-001 … 007; clarifications 1 … 4 of the specify and clarify sessions; research
// D4 … D6, D9 … D11; contracts/curriculum.md). The stored catalog (`PolarCurriculum.load()`, decoded once per process)
// is checked: 100 entries, 20 per band in band order, ids pw-001 … pw-100, world index / 10 + 1 and tier = world; per
// level the solver finds the stored witness with exactly one solving setting in the whole space and a certificate
// that `PolarWaveglassReplay.verifyCertificate` re-checks to 1, the witness verifies with
// `PolarWaveglassReplay.verify`, its actions (`PolarWaveglassReplay.actions(for:)`: the steps, then a commit) played
// through `PolarWaveglassPlay` leave it solved at the target with moveCount = moves.count ≤ budget = moveCount + slack
// ≤ 60, and the contrast breaks the disk with the stored judgement; 0 duplicate fingerprints and geometry keys; a
// reordered, a mirrored and an admitted-rotation twin of one catalog level share its geometry key and are refused
// `duplicate` by the seen check;
// on the levels of at most 4,096 settings a brute force with the public judgement finds exactly the target and
// `PuzzleValidator.certify` with `PolarWaveglassPuzzle` (uniqueness `.goal`) is valid with shortest == moveCount. The
// 10 authored recipes pass the compiler's acceptance on their own and use their idea and no later one. Each band of
// the standard manifest is compiled once per process (a shared static per band; `PROBE curriculum-compile-seconds <s>
// band <b>`, no time assertion; band 5 never twice) and its entries encode byte for byte equal to the stored band; the
// stored file is the canonical encoding of what it decodes to; with `VC_WRITE_CURRICULUM=<path>` the full catalog is
// compiled and written there instead (the band comparisons are skipped; the only `compile` call on the standard
// manifest). The digest equals a pinned constant ("RECORD" until two host runs agree; the test prints `PROBE
// curriculum-digest <value>`); another seed changes band 1's first drawn recipe and none of its authored levels; the
// first 2 entries of each band are the authored recipes in order with idea and note, and no entry uses an idea before
// its band's introduction; generated moves never decrease within a band and band medians rise strictly; palettes and
// variety values equal `LevelVarietyPlanner.planCurriculum` of the variety specification of research D10; manifest,
// shape and recipe refusals carry "r3-g09.curriculum"; a band with 1 attempt and an unreachable move range fails with
// `.exhausted`; stored-form refusals; seeds 0 and UInt64.max are accepted. Explicit types, plain loops, typed throws
// through `Result`; no wall-clock assertion.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PolarWaveglassCore

@Suite struct PolarWaveglassCurriculumTests {
    typealias Curriculum = PolarCurriculum
    typealias Manifest = PolarCurriculumManifest
    typealias Compiler = PolarWaveglassCompiler
    typealias Level = PolarWaveglassLevel
    typealias Entry = PolarCurriculumEntry
    typealias Puzzle = PolarWaveglassPuzzle
    typealias Replay = PolarWaveglassReplay
    typealias Rim = PolarWaveglassRim
    typealias Play = PolarWaveglassPlay
    typealias Lens = PolarWaveglassLevel.Lens
    typealias Gate = PolarWaveglassLevel.Gate
    typealias Shard = PolarWaveglassLevel.Shard

    /// The pinned catalog digest ("RECORD" until the writing run and two host runs agree, T-R03G0903-028).
    static let pinnedDigest: String = "c34251b0571341fe6ac6a13b4bedbef796d04f16912258896bb6b7eee667d15b"
    /// The variety palettes of research D10, in planner order.
    static let paletteOrder: [String] = ["moonglass", "tidepool", "nacre", "aurora", "ember"]
    /// The variety ranges of research D10.
    static let varietyRanges: [String: ClosedRange<Double>] = [
        "shimmer": 0.6...1.0, "bloom": 0.8...1.2, "ripple": 0.85...1.15,
    ]
    /// The 0-based band in which each idea is introduced (spec "Ideas"; contracts/curriculum.md).
    static let introductionBand: [PolarIdea: Int] = [
        .twistDial: 0, .amplitudeDial: 0, .petalDial: 1, .shard: 1, .twoModes: 2, .fixedLens: 2, .twinTwists: 3,
        .threeModes: 3, .fourModes: 4,
    ]
    /// The authored ideas in written order (research D9).
    static let authoredIdeas: [PolarIdea] = [
        .twistDial, .amplitudeDial, .petalDial, .shard, .twoModes, .fixedLens, .twinTwists, .threeModes, .fourModes,
        .practice,
    ]
    /// The largest setting count checked by the brute force and `PuzzleValidator.certify`.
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
    static let loaded: Result<Curriculum, PolarCurriculumError> = Result { () throws(PolarCurriculumError) in
        try Curriculum.load()
    }

    /// A band's fresh entries and rejection counts.
    typealias BandPart = (entries: [Entry], rejections: [String: Int])

    /// Band 0 of the standard manifest, compiled once per process.
    static let band0: Result<BandPart, PolarCurriculumError> = timedBand(0)
    /// Band 1 of the standard manifest, compiled once per process.
    static let band1: Result<BandPart, PolarCurriculumError> = timedBand(1)
    /// Band 2 of the standard manifest, compiled once per process.
    static let band2: Result<BandPart, PolarCurriculumError> = timedBand(2)
    /// Band 3 of the standard manifest, compiled once per process.
    static let band3: Result<BandPart, PolarCurriculumError> = timedBand(3)
    /// Band 4 of the standard manifest, compiled once per process.
    static let band4: Result<BandPart, PolarCurriculumError> = timedBand(4)

    /// The shared compilation of `band` (entries and rejection counts).
    static func freshPart(_ band: Int) -> Result<BandPart, PolarCurriculumError> {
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
    static func timedBand(_ band: Int) -> Result<BandPart, PolarCurriculumError> {
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let result: Result<BandPart, PolarCurriculumError> = Result { () throws(PolarCurriculumError) in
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
        let result: Result<Manifest, PolarCurriculumError> = Result { () throws(PolarCurriculumError) in
            try Manifest(id: standard.id, seed: seed, shapes: standard.shapes, authored: standard.authored)
        }
        switch result {
        case .success(let manifest): return manifest
        case .failure: return nil
        }
    }

    /// The variety specification of research D10 (scope "r03-g09", ranges in the research's order).
    static func varietySpec() throws -> VarietySpec {
        let shimmer: VarietyRange = try VarietyRange(name: "shimmer", lower: 0.6, upper: 1.0)
        let bloom: VarietyRange = try VarietyRange(name: "bloom", lower: 0.8, upper: 1.2)
        let ripple: VarietyRange = try VarietyRange(name: "ripple", lower: 0.85, upper: 1.15)
        return try VarietySpec(scope: "r03-g09", palettes: paletteOrder, ranges: [shimmer, bloom, ripple])
    }

    // MARK: Helpers

    /// The id of catalog index `index`: "pw-" and index + 1 in three digits.
    static func levelID(_ index: Int) -> String {
        CurriculumText.levelID(prefix: "pw", index: index)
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

    /// The witness stored in `entry`, as `PolarWaveglassReplay.verify` takes it.
    static func witness(_ entry: Entry) -> PolarWitness {
        PolarWitness(target: entry.target, moves: entry.moves, changedVariables: entry.changedVariables,
                     solutionCount: entry.solutionCount, work: entry.work, contrast: entry.contrast,
                     certificate: nil, contradictsFlag: false)
    }

    /// The largest step count between two boards of `level`: 12 per twist dial plus ⌊|allowed| / 2⌋ per petal or
    /// amplitude dial.
    static func largestDistance(_ level: Level) -> Int {
        var total: Int = 0
        for variable in Rim.variables(level) {
            let size: Int = Rim.domain(level, variable).count
            total += size / 2
        }
        return total
    }

    /// Every setting the public judgement solves, over all domain values of the variables in odometer order (last
    /// variable fastest), fixed dials at their start. Cost: one judgement per setting; call only below
    /// ``bruteForceCap``.
    static func bruteForce(_ level: Level) -> [PolarSetting] {
        let variables: [PolarVariable] = Rim.variables(level)
        var sizes: [Int] = []
        for variable in variables { sizes.append(Rim.domain(level, variable).count) }
        var values: [Int] = [Int](repeating: 0, count: variables.count)
        var found: [PolarSetting] = []
        for _ in 0..<level.settingCount {
            if let setting = Rim.setting(level, values: values), Rim.judge(level, setting) == .solved {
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
    static func refusal(_ body: () throws(PolarCurriculumError) -> Void) -> PolarCurriculumError? {
        let result: Result<Void, PolarCurriculumError> = Result { () throws(PolarCurriculumError) in
            try body()
        }
        switch result {
        case .success: return nil
        case .failure(let error): return error
        }
    }

    /// The manifest of seed 1 with `shapes`, `authored` and `id`, or its refusal.
    static func refusal(shapes: [PolarBandShape], authored: [PolarRecipe],
                        id: String = "polar-waveglass") -> PolarCurriculumError? {
        refusal { () throws(PolarCurriculumError) in
            _ = try Manifest(id: id, seed: 1, shapes: shapes, authored: authored)
        }
    }

    /// `shape` with other values (nil keeps the shape's own).
    static func reshaped(_ shape: PolarBandShape, name: String? = nil, lenses: ClosedRange<Int>? = nil,
                         dials: ClosedRange<Int>? = nil, twistDials: Int? = nil, kinds: [PolarDial]? = nil,
                         listSizes: ClosedRange<Int>? = nil, maxAmplitude: Int? = nil,
                         shards: ClosedRange<Int>? = nil, halfWidth: ClosedRange<Int>? = nil,
                         moves: ClosedRange<Int>? = nil, slack: Int? = nil, attempts: Int? = nil) -> PolarBandShape {
        PolarBandShape(name: name ?? shape.name, lenses: lenses ?? shape.lenses, dials: dials ?? shape.dials,
                       twistDials: twistDials ?? shape.twistDials, kinds: kinds ?? shape.kinds,
                       listSizes: listSizes ?? shape.listSizes, maxAmplitude: maxAmplitude ?? shape.maxAmplitude,
                       shards: shards ?? shape.shards, halfWidth: halfWidth ?? shape.halfWidth,
                       moves: moves ?? shape.moves, slack: slack ?? shape.slack, attempts: attempts ?? shape.attempts)
    }

    /// `recipe` with other parts (nil keeps the recipe's own).
    static func rebuilt(_ recipe: PolarRecipe, base: Int? = nil, lenses: [Lens]? = nil, gates: [Gate]? = nil,
                        target: PolarSetting? = nil, slack: Int? = nil, idea: PolarIdea?? = nil,
                        note: String?? = nil) -> PolarRecipe {
        PolarRecipe(base: base ?? recipe.base, lenses: lenses ?? recipe.lenses, gates: gates ?? recipe.gates,
                    shards: recipe.shards, target: target ?? recipe.target, slack: slack ?? recipe.slack,
                    idea: idea ?? recipe.idea, note: note ?? recipe.note)
    }

    /// `recipe`'s lenses with every start value set to the target's (so the start equals the target).
    static func startingAtTarget(_ recipe: PolarRecipe) -> [Lens] {
        var list: [Lens] = []
        for index in 0..<recipe.lenses.count {
            let lens: Lens = recipe.lenses[index]
            list.append(Lens(petals: recipe.target.petals[index], allowedPetals: lens.allowedPetals,
                             amplitude: recipe.target.amplitudes[index], allowedAmplitudes: lens.allowedAmplitudes,
                             twist: recipe.target.twists[index], twistAdjustable: lens.twistAdjustable))
        }
        return list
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
    static func firstDrawn(_ shape: PolarBandShape, seed: UInt64, index: Int) -> PolarRecipe? {
        let levelSeed: UInt64 = SeedDerivation.derive(seed, index: UInt64(index))
        for attempt in 0..<max(0, shape.attempts) {
            var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(levelSeed, index: UInt64(attempt)))
            if let recipe = Compiler.generate(shape, random: &random) { return recipe }
        }
        return nil
    }

    /// `value` reduced into 0 … 23.
    static func ring(_ value: Int) -> Int {
        ((value % Level.spokes) + Level.spokes) % Level.spokes
    }

    /// Whether `a` sorts before `b` by (sector, lo, hi).
    static func shardOrder(_ a: Shard, _ b: Shard) -> Bool {
        if a.sector != b.sector { return a.sector < b.sector }
        if a.lo != b.lo { return a.lo < b.lo }
        return a.hi < b.hi
    }

    /// The recipe of `level` and `target` with `slack`, no idea and no note.
    static func recipe(of level: Level, target: PolarSetting, slack: Int) -> PolarRecipe {
        PolarRecipe(base: level.base, lenses: level.lenses, gates: level.gates, shards: level.shards, target: target,
                    slack: slack, idea: nil, note: nil)
    }

    /// The same puzzle with the lenses and the shards listed in reverse order (the target's lists reversed with them).
    static func reorderedTwin(_ level: Level, target: PolarSetting, slack: Int) -> PolarRecipe {
        let target: PolarSetting = PolarSetting(petals: Array(target.petals.reversed()),
                                                amplitudes: Array(target.amplitudes.reversed()),
                                                twists: Array(target.twists.reversed()))
        return PolarRecipe(base: level.base, lenses: Array(level.lenses.reversed()), gates: level.gates,
                           shards: Array(level.shards.reversed()), target: target, slack: slack, idea: nil,
                           note: nil)
    }

    /// The mirror image (spec clarification 4): spoke s → −s, sector k → −k − 1, every twist t → −t, all mod 24;
    /// gates re-sorted by spoke and shards by (sector, lo, hi).
    static func mirroredTwin(_ level: Level, target: PolarSetting, slack: Int) -> PolarRecipe {
        var lenses: [Lens] = []
        for lens in level.lenses {
            lenses.append(Lens(petals: lens.petals, allowedPetals: lens.allowedPetals, amplitude: lens.amplitude,
                               allowedAmplitudes: lens.allowedAmplitudes, twist: ring(-lens.twist),
                               twistAdjustable: lens.twistAdjustable))
        }
        var gates: [Gate] = []
        for gate in level.gates { gates.append(Gate(spoke: ring(-gate.spoke), lo: gate.lo, hi: gate.hi)) }
        gates.sort { (a: Gate, b: Gate) -> Bool in a.spoke < b.spoke }
        var shards: [Shard] = []
        for shard in level.shards { shards.append(Shard(sector: ring(-shard.sector - 1), lo: shard.lo, hi: shard.hi)) }
        shards.sort(by: shardOrder)
        var twists: [Int] = []
        for twist in target.twists { twists.append(ring(-twist)) }
        let mirrored: PolarSetting = PolarSetting(petals: target.petals, amplitudes: target.amplitudes, twists: twists)
        return PolarRecipe(base: level.base, lenses: lenses, gates: gates, shards: shards, target: mirrored,
                           slack: slack, idea: nil, note: nil)
    }

    /// The smallest k in 1 … 23 for which the rotation by k spokes is admitted (for every lens, petals · k mod 24 is
    /// the same for all its allowed petal counts), or nil.
    static func admittedRotation(_ level: Level) -> Int? {
        for k in 1..<Level.spokes {
            var admitted: Bool = true
            for lens in level.lenses {
                var images: Set<Int> = []
                for petals in lens.allowedPetals { images.insert(ring(petals * k)) }
                if images.count != 1 { admitted = false }
            }
            if admitted { return k }
        }
        return nil
    }

    /// The rotation by `k` spokes (spec clarification 4): spoke s → s + k, sector → sector + k, every twist
    /// t → t + petals · k, all mod 24; gates re-sorted by spoke and shards by (sector, lo, hi).
    static func rotatedTwin(_ level: Level, target: PolarSetting, slack: Int, by k: Int) -> PolarRecipe {
        var lenses: [Lens] = []
        for lens in level.lenses {
            lenses.append(Lens(petals: lens.petals, allowedPetals: lens.allowedPetals, amplitude: lens.amplitude,
                               allowedAmplitudes: lens.allowedAmplitudes, twist: ring(lens.twist + lens.petals * k),
                               twistAdjustable: lens.twistAdjustable))
        }
        var gates: [Gate] = []
        for gate in level.gates { gates.append(Gate(spoke: ring(gate.spoke + k), lo: gate.lo, hi: gate.hi)) }
        gates.sort { (a: Gate, b: Gate) -> Bool in a.spoke < b.spoke }
        var shards: [Shard] = []
        for shard in level.shards { shards.append(Shard(sector: ring(shard.sector + k), lo: shard.lo, hi: shard.hi)) }
        shards.sort(by: shardOrder)
        var twists: [Int] = []
        for lens in 0..<target.twists.count { twists.append(ring(target.twists[lens] + target.petals[lens] * k)) }
        let rotated: PolarSetting = PolarSetting(petals: target.petals, amplitudes: target.amplitudes, twists: twists)
        return PolarRecipe(base: level.base, lenses: lenses, gates: gates, shards: shards, target: rotated,
                           slack: slack, idea: nil, note: nil)
    }

    // MARK: Authored recipes (research D9)

    @Test(arguments: 0..<10) func authoredRecipePassesTheChecks(index: Int) throws {
        let recipe: PolarRecipe = Manifest.standard.authored[index]
        let band: Int = index / Manifest.authoredPerBand
        let catalogIndex: Int = Self.bandStart(band) + index % Manifest.authoredPerBand
        #expect(recipe.idea == Self.authoredIdeas[index], "authored \(index)")
        let level: Level = try Compiler.level(from: recipe, id: Self.levelID(catalogIndex), budget: Self.budgetCap)
        #expect(level.startSetting == recipe.start, "authored \(index)")
        let accepted: Result<PolarWitness, CurriculumRejection> = Compiler.accept(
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
        if level.settingCount <= Self.bruteForceCap {
            let solutions: [PolarSetting] = Self.bruteForce(level)
            let expected: [PolarSetting] = [recipe.target]
            #expect(solutions == expected, "authored \(index)")
        }
        print("PROBE curriculum-authored \(index) moves \(witness.moveCount) settings \(level.settingCount) "
              + "work \(witness.work) certificate \(certificate.entries.count)")

        let used: Set<PolarIdea> = Compiler.ideas(level)
        #expect(!used.contains(.practice), "authored \(index)")
        if let idea = recipe.idea, idea != .practice {
            #expect(used.contains(idea), "authored \(index) does not use \(idea): \(used)")
        }
        for idea in used {
            let introduced: Int = Self.introductionBand[idea] ?? Int.max
            #expect(introduced <= band, "authored \(index) uses \(idea) before band \(introduced)")
        }
    }

    // MARK: Catalog (SC-001)

    @Test func catalogShapeAndIDs() throws {
        let catalog: Curriculum = try Self.catalog()
        #expect(catalog.id == "polar-waveglass")
        #expect(catalog.id == Manifest.standard.id)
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
        #expect(Self.levelID(0) == "pw-001")
        #expect(Self.levelID(99) == "pw-100")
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

    /// SC-R03G0903-003: a reordered, a mirrored and an admitted-rotation twin of a catalog level (the first with two
    /// or more lenses, an admitted rotation and three twins that differ from it) have its geometry key and are refused
    /// `duplicate` by the seen check once its key is known.
    @Test func twinsShareTheKeyAndAreRefused() throws {
        let catalog: Curriculum = try Self.catalog()
        var chosen: (entry: Entry, twins: [PolarRecipe])? = nil
        for entry in catalog.entries where chosen == nil && entry.level.lenses.count >= 2 {
            guard let k = Self.admittedRotation(entry.level) else { continue }
            let slack: Int = Self.slack(of: entry)
            let twins: [PolarRecipe] = [
                Self.reorderedTwin(entry.level, target: entry.target, slack: slack),
                Self.mirroredTwin(entry.level, target: entry.target, slack: slack),
                Self.rotatedTwin(entry.level, target: entry.target, slack: slack, by: k),
            ]
            var distinct: Bool = true
            for twin in twins {
                let built: Result<Level, PolarWaveglassError> = Result { () throws(PolarWaveglassError) in
                    try Compiler.level(from: twin, id: entry.level.id, budget: entry.level.budget)
                }
                guard case .success(let level) = built, level.fingerprint != entry.level.fingerprint else {
                    distinct = false
                    continue
                }
            }
            if distinct { chosen = (entry, twins) }
        }
        let found: (entry: Entry, twins: [PolarRecipe]) = try #require(chosen, "no catalog level with three twins")
        let entry: Entry = found.entry
        let key: String = Compiler.geometryKey(entry.level)
        print("PROBE curriculum-twins \(entry.level.id)")
        for position in 0..<found.twins.count {
            let twin: PolarRecipe = found.twins[position]
            let level: Level = try Compiler.level(from: twin, id: entry.level.id, budget: entry.level.budget)
            #expect(Compiler.geometryKey(level) == key, "twin \(position) of \(entry.level.id)")
            #expect(level.fingerprint != entry.level.fingerprint, "twin \(position) of \(entry.level.id)")
            #expect(Rim.judge(level, twin.target) == .solved, "twin \(position) of \(entry.level.id)")
            // Unknown key: the twin passes every check on its own; known key: refused as a duplicate.
            var fresh: Set<String> = []
            let accepted: PolarCurriculumError? = Self.refusal { () throws(PolarCurriculumError) in
                _ = try Compiler.checkAuthored(twin, index: 0, band: entry.band, seen: &fresh)
            }
            #expect(accepted == nil, "twin \(position) of \(entry.level.id): \(String(describing: accepted))")
            var seen: Set<String> = [key]
            let refused: PolarCurriculumError? = Self.refusal { () throws(PolarCurriculumError) in
                _ = try Compiler.checkAuthored(twin, index: 0, band: entry.band, seen: &seen)
            }
            #expect(refused == .recipe(index: 0, reason: "duplicate"), "twin \(position) of \(entry.level.id)")
            #expect(refused?.reasonCode == "r3-g09.curriculum")
        }
    }

    // MARK: Uniqueness and witnesses (SC-001, SC-002)

    @Test(arguments: 0..<100) func uniqueCertifiedAnswerAndWitness(index: Int) throws {
        let catalog: Curriculum = try Self.catalog()
        try #require(index < catalog.entries.count)
        let entry: Entry = catalog.entries[index]
        let level: Level = entry.level
        let id: String = level.id

        let result: PolarSolverResult = try PolarWaveglassSolver.solve(level, budget: Compiler.workBudget)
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
        let actions: [PolarWaveglassAction] = Replay.actions(for: Self.witness(entry))
        #expect(actions.count == entry.moveCount + 1, "\(id)")
        for action in actions {
            if case .failure(let rejection) = play.apply(action) {
                Issue.record("\(id) refuses \(action): \(rejection)")
            }
        }
        #expect(play.outcome == .solved, "\(id)")
        #expect(play.setting == entry.target, "\(id)")
        #expect(play.moves == entry.moveCount, "\(id)")

        let contrast: PolarContrast = try #require(entry.contrast, "\(id) has no contrast")
        let puzzle: Puzzle = Puzzle(level: level)
        let moved: PolarSetting = try #require(puzzle.apply(contrast.move, to: entry.target), "\(id)")
        let judgement: PolarJudgement = Rim.physicalJudge(level, moved)
        #expect(judgement != .solved, "\(id)")
        #expect(judgement == contrast.reason, "\(id)")
    }

    /// Spec SC-R03G0903-002: the brute force and `PuzzleValidator.certify` on every level of at most 4,096 settings.
    @Test(arguments: 0..<100) func bruteForceAndCertify(index: Int) throws {
        let catalog: Curriculum = try Self.catalog()
        try #require(index < catalog.entries.count)
        let entry: Entry = catalog.entries[index]
        let level: Level = entry.level
        guard level.settingCount <= Self.bruteForceCap else { return }

        let solutions: [PolarSetting] = Self.bruteForce(level)
        let expected: [PolarSetting] = [entry.target]
        #expect(solutions == expected, "\(level.id): solving settings \(solutions)")

        // Every board lies within the largest distance of the start, so this depth covers every board.
        let puzzle: Puzzle = Puzzle(level: level)
        let depth: Int = max(1, Self.largestDistance(level))
        let branching: Int = max(1, 2 * Rim.variables(level).count)
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: depth, maxBranching: branching,
                                                        nodeBudget: 1_000_000)
        let puzzleLevel: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(
            rulesID: puzzle.rulesID, start: puzzle.start, solution: entry.moves, uniqueness: .goal, budget: budget)
        let certificate: PuzzleCertificate = PuzzleValidator.certify(puzzleLevel, rules: puzzle)
        #expect(certificate.verdict == .valid, "\(level.id)")
        #expect(certificate.shortest == entry.moveCount, "\(level.id)")
        #expect(certificate.solvedStates == 1, "\(level.id)")
    }

    /// How many levels the brute force reaches (bands 1–4 all, the spec's largest spaces 24 … 1,728; band 5 up to
    /// 5,184 settings).
    @Test func bruteForceCoverage() throws {
        let catalog: Curriculum = try Self.catalog()
        var covered: Int = 0
        var largest: Int = 0
        for entry in catalog.entries {
            let count: Int = entry.level.settingCount
            largest = max(largest, count)
            if count <= Self.bruteForceCap { covered += 1 }
            if entry.band < 4 { #expect(count <= Self.bruteForceCap, "\(entry.level.id) settings \(count)") }
        }
        print("PROBE curriculum-brute-force-levels \(covered) largest \(largest)")
        #expect(covered >= 4 * Manifest.perBand)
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
            var petals: [String] = []
            for value in entry.target.petals { petals.append(String(value)) }
            var amplitudes: [String] = []
            for value in entry.target.amplitudes { amplitudes.append(String(value)) }
            var twists: [String] = []
            for value in entry.target.twists { twists.append(String(value)) }
            text += "\(entry.level.fingerprint) \(entry.moveCount) p=" + petals.joined(separator: ",") + ";a="
                + amplitudes.joined(separator: ",") + ";t=" + twists.joined(separator: ",") + "\n"
        }
        #expect(catalog.digest == StableHash.sha256Hex(Array(text.utf8)))
        let entry: Entry = try #require(catalog.entries.first)
        let line: String = Curriculum.digestLine(entry)
        #expect(line == entry.level.fingerprint + " " + String(entry.moveCount) + " " + entry.target.line)
        #expect(line.split(separator: " ").count == 3)
    }

    @Test(arguments: 0..<5) func bandEqualsFreshCompile(band: Int) throws {
        guard Self.writePath == nil else { return }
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
        // Sorted keys: the document opens with its first key in byte order.
        let text: String = String(decoding: stored, as: UTF8.self)
        #expect(text.hasPrefix("{\"digest\":\""))
        #expect(text.hasSuffix("}\n"))
        print("PROBE curriculum-bytes \(stored.count)")
        #expect(stored.count < 1_000_000)
        let decoded: Curriculum = try Curriculum.decode(stored)
        #expect(decoded == catalog)
        #expect(decoded.encoded() == data)
        #expect(decoded.digest == catalog.digest)
    }

    /// US2 scenario 2 (band 1 only): another seed changes band 1's first drawn recipe and none of its authored levels.
    @Test func anotherSeedChangesOnlyGeneratedLevels() throws {
        let catalog: Curriculum = try Self.catalog()
        let standard: Manifest = Manifest.standard
        let other: Manifest = try #require(Self.reseeded(standard.seed ^ 1))
        #expect(other.authored == standard.authored)
        let band: Int = 0
        // The first generated position of the band: authored recipes use no draw.
        let index: Int = Self.bandStart(band) + Manifest.authoredPerBand
        let shape: PolarBandShape = standard.shapes[band]
        let first: PolarRecipe? = Self.firstDrawn(shape, seed: standard.seed, index: index)
        let second: PolarRecipe? = Self.firstDrawn(shape, seed: other.seed, index: index)
        #expect(first != nil && second != nil, "band \(band)")
        #expect(first != second, "band \(band): another seed draws the same first recipe")
        for position in 0..<Manifest.authoredPerBand {
            let entry: Entry = catalog.entries[Self.bandStart(band) + position]
            let recipe: PolarRecipe = other.authored[band * Manifest.authoredPerBand + position]
            let rebuilt: Level = try Compiler.level(from: recipe, id: entry.level.id, budget: entry.level.budget)
            #expect(rebuilt == entry.level, "\(entry.level.id)")
        }
    }

    // MARK: Teaching (SC-005)

    @Test func authoredLevelsOpenEachBand() throws {
        let catalog: Curriculum = try Self.catalog()
        let authored: [PolarRecipe] = Manifest.standard.authored
        for band in 0..<Manifest.bandCount {
            for position in 0..<Manifest.perBand {
                let entry: Entry = catalog.entries[Self.bandStart(band) + position]
                guard position < Manifest.authoredPerBand else {
                    #expect(entry.idea == nil && entry.note == nil, "\(entry.level.id)")
                    #expect(!entry.authored, "\(entry.level.id)")
                    continue
                }
                let recipe: PolarRecipe = authored[band * Manifest.authoredPerBand + position]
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
        let catalog: Curriculum = try Self.catalog()
        for index in 0..<Self.authoredIdeas.count {
            let catalogIndex: Int = Self.bandStart(index / Manifest.authoredPerBand) + index % Manifest.authoredPerBand
            #expect(catalog.entries[catalogIndex].idea == Self.authoredIdeas[index], "authored \(index)")
        }
        for idea in PolarIdea.allCases where idea != .practice {
            #expect(Compiler.introduction(of: idea) == Self.introductionBand[idea], "\(idea)")
        }
        for entry in catalog.entries {
            let used: Set<PolarIdea> = Compiler.ideas(entry.level)
            #expect(!used.contains(.practice), "\(entry.level.id)")
            for idea in used {
                let introduced: Int = Self.introductionBand[idea] ?? Int.max
                #expect(introduced <= entry.band, "\(entry.level.id) uses \(idea) before band \(introduced)")
            }
            if let idea = entry.idea, idea != .practice {
                #expect(used.contains(idea), "\(entry.level.id) does not use \(idea)")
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
                moves.append(catalog.entries[Self.bandStart(band) + position].moveCount)
            }
            for i in 1..<moves.count {
                #expect(moves[i - 1] <= moves[i], "band \(band) moves \(moves)")
            }
            let shape: PolarBandShape = Manifest.standard.shapes[band]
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
        let spec: VarietySpec = try Self.varietySpec()
        let planned: [LevelVariety] = LevelVarietyPlanner.planCurriculum(
            spec, seed: Manifest.standard.seed, bands: Manifest.bandCount, perBand: Manifest.perBand)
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
        let shapes: [PolarBandShape] = standard.shapes
        let authored: [PolarRecipe] = standard.authored
        var shapes4: [PolarBandShape] = shapes
        shapes4.removeLast()
        var authored9: [PolarRecipe] = authored
        authored9.removeLast()

        // Shape refusals, one per field and bound, in the check order.
        var shapeCases: [(Int, PolarBandShape, String)] = []
        shapeCases.append((0, Self.reshaped(shapes[0], name: ""), "name"))
        shapeCases.append((0, Self.reshaped(shapes[0], name: String(repeating: "b", count: 33)), "name"))
        shapeCases.append((0, Self.reshaped(shapes[0], lenses: 0...1), "lenses"))
        shapeCases.append((4, Self.reshaped(shapes[4], lenses: 3...5), "lenses"))
        shapeCases.append((1, Self.reshaped(shapes[1], dials: 0...2), "dials"))
        shapeCases.append((4, Self.reshaped(shapes[4], dials: 3...13), "dials"))
        // Band 1 has one lens, so it cannot hold four adjustable dials (3 per lens).
        shapeCases.append((0, Self.reshaped(shapes[0], dials: 1...4), "dials"))
        shapeCases.append((0, Self.reshaped(shapes[0], twistDials: -1), "twistDials"))
        shapeCases.append((0, Self.reshaped(shapes[0], twistDials: 2), "twistDials"))
        shapeCases.append((1, Self.reshaped(shapes[1], kinds: []), "kinds"))
        shapeCases.append((1, Self.reshaped(shapes[1], kinds: [.twist, .amplitude]), "kinds"))
        shapeCases.append((1, Self.reshaped(shapes[1], kinds: [.twist, .twist]), "kinds"))
        shapeCases.append((2, Self.reshaped(shapes[2], listSizes: 1...3), "listSizes"))
        shapeCases.append((2, Self.reshaped(shapes[2], listSizes: 2...7), "listSizes"))
        shapeCases.append((2, Self.reshaped(shapes[2], maxAmplitude: 0), "maxAmplitude"))
        shapeCases.append((2, Self.reshaped(shapes[2], maxAmplitude: 5), "maxAmplitude"))
        shapeCases.append((3, Self.reshaped(shapes[3], shards: 2...25), "shards"))
        shapeCases.append((3, Self.reshaped(shapes[3], halfWidth: 0...17), "halfWidth"))
        shapeCases.append((3, Self.reshaped(shapes[3], moves: 0...3), "moves"))
        shapeCases.append((3, Self.reshaped(shapes[3], moves: 4...33), "moves"))
        shapeCases.append((4, Self.reshaped(shapes[4], slack: 11), "slack"))
        shapeCases.append((4, Self.reshaped(shapes[4], slack: -1), "slack"))
        shapeCases.append((0, Self.reshaped(shapes[0], attempts: 0), "attempts"))
        shapeCases.append((4, Self.reshaped(shapes[4], attempts: 10_001), "attempts"))

        // Recipe refusals, generic over the authored recipes (no value of agent D's recipes is assumed).
        var recipeCases: [(Int, PolarRecipe, String)] = []
        let first: PolarRecipe = authored[0]
        let gate: Gate = first.gates[0]
        var badGates: [Gate] = first.gates
        badGates[0] = Gate(spoke: gate.spoke, lo: gate.hi + 1, hi: gate.hi)
        recipeCases.append((0, Self.rebuilt(first, gates: badGates), "r3-g09.window"))
        recipeCases.append((1, Self.rebuilt(authored[1], base: 0), "r3-g09.base"))
        // The start never solves a catalog level (one solving setting, the target, which differs from the start).
        recipeCases.append((2, Self.rebuilt(authored[2], target: authored[2].start), "target"))
        var offBoard: PolarSetting = authored[3].target
        offBoard.twists[0] = Level.spokes
        recipeCases.append((3, Self.rebuilt(authored[3], target: offBoard), "target"))
        let shortTarget: PolarSetting = PolarSetting(petals: [], amplitudes: [], twists: [])
        recipeCases.append((4, Self.rebuilt(authored[4], target: shortTarget), "target"))
        recipeCases.append((5, Self.rebuilt(authored[5], lenses: Self.startingAtTarget(authored[5])), "start"))
        recipeCases.append((6, Self.rebuilt(authored[6], slack: 11), "slack"))
        recipeCases.append((6, Self.rebuilt(authored[6], slack: -1), "slack"))
        let missingIdea: PolarIdea? = nil
        recipeCases.append((7, Self.rebuilt(authored[7], idea: .some(missingIdea)), "idea"))
        let tooLong: String? = String(repeating: "n", count: 81)
        recipeCases.append((8, Self.rebuilt(authored[8], note: .some(tooLong)), "note"))
        let empty: String? = ""
        recipeCases.append((9, Self.rebuilt(authored[9], note: .some(empty)), "note"))
        let missingNote: String? = nil
        recipeCases.append((0, Self.rebuilt(first, note: .some(missingNote)), "note"))

        var cases: [(PolarCurriculumError?, PolarCurriculumError)] = []
        cases.append((Self.refusal(shapes: shapes, authored: authored, id: "Polar_Waveglass"), .manifest("id")))
        cases.append((Self.refusal(shapes: shapes, authored: authored, id: ""), .manifest("id")))
        cases.append((Self.refusal(shapes: shapes, authored: authored, id: String(repeating: "p", count: 65)),
                      .manifest("id")))
        cases.append((Self.refusal(shapes: shapes4, authored: authored), .manifest("shapes")))
        cases.append((Self.refusal(shapes: shapes, authored: authored9), .manifest("authored")))
        for (band, shape, reason) in shapeCases {
            var list: [PolarBandShape] = shapes
            list[band] = shape
            cases.append((Self.refusal(shapes: list, authored: authored), .shape(band: band, reason: reason)))
        }
        for (index, recipe, reason) in recipeCases {
            var list: [PolarRecipe] = authored
            list[index] = recipe
            cases.append((Self.refusal(shapes: shapes, authored: list), .recipe(index: index, reason: reason)))
        }
        // The id is checked before the shapes, the shapes before the recipes.
        var both: [PolarBandShape] = shapes
        both[4] = Self.reshaped(shapes[4], slack: 11)
        var bothRecipes: [PolarRecipe] = authored
        bothRecipes[0] = Self.rebuilt(first, slack: 11)
        cases.append((Self.refusal(shapes: both, authored: bothRecipes, id: "Polar"), .manifest("id")))
        cases.append((Self.refusal(shapes: both, authored: bothRecipes), .shape(band: 4, reason: "slack")))

        #expect(cases.count >= 6)
        for (found, expected) in cases {
            #expect(found == expected)
            #expect(found?.reasonCode == "r3-g09.curriculum")
        }
        #expect(Self.refusal(shapes: shapes, authored: authored) == nil)
        #expect(Self.refusal(shapes: shapes, authored: authored, id: String(repeating: "p", count: 64)) == nil)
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
        let inputs: [(Data, PolarCurriculumError)] = [
            (schemaTwo, .schema(2)), (tampered, .digest), (shortSeed, .resource), (upperSeed, .resource),
            (malformed, .resource), (placeholder, .resource),
        ]
        for (data, expected) in inputs {
            let found: PolarCurriculumError? = Self.refusal { () throws(PolarCurriculumError) in
                _ = try Curriculum.decode(data)
            }
            #expect(found == expected)
            #expect(found?.reasonCode == "r3-g09.curriculum")
        }
        let accepted: PolarCurriculumError? = Self.refusal { () throws(PolarCurriculumError) in
            _ = try Curriculum.decode(empty.encoded())
        }
        #expect(accepted == nil)
    }

    /// A stored entry whose level is noncanonical or out of range, or whose move row, move count, contrast text,
    /// idea, world or tier is malformed, is refused as `resource`; a tampered digest as `digest`.
    @Test func malformedStoredEntriesAreRefused() throws {
        let catalog: Curriculum = try Self.catalog()
        let entry: Entry = try #require(catalog.entries.first)
        let single: Curriculum = Curriculum(id: catalog.id, seed: catalog.seed, entries: [entry], rejections: [:])
        let text: String = String(decoding: single.encoded(), as: UTF8.self)
        var bad: [String] = []

        let move: PolarWaveglassPuzzle.Move = try #require(entry.moves.first)
        let control: String = move.variable.controlID
        let row: String = "\"moves\":[[\"\(control)\",\(move.direction)]"
        #expect(text.contains(row))
        bad.append(text.replacingOccurrences(of: row, with: "\"moves\":[[\"lens.0\",\(move.direction)]"))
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

        if let contrast = entry.contrast {
            let reason: String = "\"reason\":\"" + contrast.reason.canonicalText + "\""
            #expect(text.contains(reason))
            bad.append(text.replacingOccurrences(of: reason, with: "\"reason\":\"solved\""))
            bad.append(text.replacingOccurrences(of: reason, with: "\"reason\":\"gateMissed:01\""))
        }

        // World and tier: the world is the entry's last key, the tier sits before `variety`.
        let world: String = "\"world\":\(entry.world)}"
        #expect(text.contains(world))
        bad.append(text.replacingOccurrences(of: world, with: "\"world\":\(entry.world + 1)}"))
        let tier: String = "\"tier\":\(entry.tier),"
        #expect(text.contains(tier))
        bad.append(text.replacingOccurrences(of: tier, with: "\"tier\":\(entry.tier + 1),"))

        // A level object with an unknown key re-encodes to bytes the level decoder calls noncanonical.
        let levelStart: String = "\"level\":{\"base\":\(entry.level.base),"
        #expect(text.contains(levelStart))
        let unknownKey: String = "\"level\":{\"aaa\":0,\"base\":\(entry.level.base),"
        bad.append(text.replacingOccurrences(of: levelStart, with: unknownKey))
        // A base of 0 is refused by the level rules.
        bad.append(text.replacingOccurrences(of: levelStart, with: "\"level\":{\"base\":0,"))

        for corrupted in bad {
            #expect(corrupted != text)
            // The entry checks run before the digest check, so each corruption is refused as `resource`.
            let found: PolarCurriculumError? = Self.refusal { () throws(PolarCurriculumError) in
                _ = try Curriculum.decode(Data(corrupted.utf8))
            }
            #expect(found == .resource, "\(String(describing: found))")
            #expect(found?.reasonCode == "r3-g09.curriculum")
        }
        let zeros: String = String(repeating: "0", count: 64)
        let tampered: String = text.replacingOccurrences(of: single.digest, with: zeros)
        let digestRefusal: PolarCurriculumError? = Self.refusal { () throws(PolarCurriculumError) in
            _ = try Curriculum.decode(Data(tampered.utf8))
        }
        #expect(digestRefusal == .digest)
        let intact: PolarCurriculumError? = Self.refusal { () throws(PolarCurriculumError) in
            _ = try Curriculum.decode(Data(text.utf8))
        }
        #expect(intact == nil)
    }

    @Test func storedTextRoundTrips() {
        let variables: [PolarVariable] = [PolarVariable(lens: 0, dial: .petals),
                                          PolarVariable(lens: 1, dial: .amplitude),
                                          PolarVariable(lens: 3, dial: .twist)]
        for variable in variables {
            for direction in [1, -1] {
                #expect(Curriculum.move(control: variable.controlID, direction: direction)
                        == PolarWaveglassPuzzle.Move(variable: variable, direction: direction))
            }
        }
        let badControls: [String] = ["", "lens", "lens.0", "lens0", "lens0.", "lens01.petals", "lens-1.twist",
                                     "Lens0.twist", "lens0.colour", "lens0.twist.1"]
        for text in badControls { #expect(Curriculum.move(control: text, direction: 1) == nil, "\(text)") }
        #expect(Curriculum.move(control: "lens0.twist", direction: 0) == nil)
        #expect(Curriculum.move(control: "lens0.twist", direction: 2) == nil)
        #expect(Curriculum.move(control: "lens0.twist", direction: -2) == nil)

        let judgements: [PolarJudgement] = [
            .gateMissed(gate: 0), .gateMissed(gate: 11), .crestOutsideWindow(gate: 2, radius: 147),
            .strayCrest(spoke: 23, radius: 98), .shardCrossed(shard: 5, low: 120, high: 161),
        ]
        for judgement in judgements {
            #expect(Curriculum.judgement(text: judgement.canonicalText) == judgement, "\(judgement.canonicalText)")
        }
        let badJudgements: [String] = ["", "solved", "impossible", "gateMissed", "gateMissed:", "gateMissed:01",
                                       "gateMissed:1,2", "crestOutsideWindow:2", "crestOutsideWindow:2,-147",
                                       "strayCrest:23", "strayCrest:+23,98", "shardCrossed:5,120",
                                       "shardCrossed:5,120,161,1", "GateMissed:0", "gateMissed:0:1",
                                       "shardCrossed:5,120,"]
        for text in badJudgements { #expect(Curriculum.judgement(text: text) == nil, "\(text)") }
    }

    @Test func oneAttemptBandIsExhausted() throws {
        let standard: Manifest = Manifest.standard
        var shapes: [PolarBandShape] = standard.shapes
        // One lens with one dial: at most 12 steps from any target, so no start lies 25 … 30 steps away.
        shapes[0] = Self.reshaped(shapes[0], moves: 25...30, attempts: 1)
        let manifest: Manifest = try Manifest(id: standard.id, seed: standard.seed, shapes: shapes,
                                              authored: standard.authored)
        let found: PolarCurriculumError? = Self.refusal { () throws(PolarCurriculumError) in
            _ = try Compiler.compileBand(manifest, band: 0)
        }
        #expect(found?.reasonCode == "r3-g09.curriculum")
        guard case .some(.exhausted(let band, let level, let rejections)) = found else {
            Issue.record("expected exhaustion, found \(String(describing: found))")
            return
        }
        #expect(band == 0)
        #expect(level == Manifest.authoredPerBand)
        var total: Int = 0
        for (_, count) in rejections { total += count }
        #expect(total == 1, "rejections \(rejections)")
        // No partial catalog: the whole compilation refuses with the same error (band 0 is compiled first).
        let whole: PolarCurriculumError? = Self.refusal { () throws(PolarCurriculumError) in
            _ = try Compiler.compile(manifest)
        }
        #expect(whole == found)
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
            let decoded: Result<Curriculum, PolarCurriculumError> = Result { () throws(PolarCurriculumError) in
                try Curriculum.decode(catalog.encoded())
            }
            #expect((try? decoded.get()) == catalog)
        }
    }

    @Test func standardManifestShape() {
        let standard: Manifest = Manifest.standard
        #expect(standard.id == "polar-waveglass")
        #expect(standard.seed == 0x5057_474C_4153_5332)
        #expect(Curriculum.schema == 1)
        #expect(Curriculum.resourceName == "PolarWaveglassCurriculum")
        #expect(Manifest.perBand == 20)
        #expect(Manifest.authoredPerBand == 2)
        #expect(Manifest.bandCount == 5)
        #expect(Manifest.maxNoteLength == 80)
        #expect(Manifest.maxIDLength == 64)
        #expect(standard.shapes.count == 5)
        #expect(standard.authored.count == 10)
        var names: [String] = []
        for shape in standard.shapes { names.append(shape.name) }
        let expectedNames: [String] = ["first-twist", "petals-and-shards", "two-lenses", "twin-twists", "four-lenses"]
        #expect(names == expectedNames)
        // The spec's band table (data-model.md).
        let all: [PolarDial] = [.petals, .amplitude, .twist]
        let lenses: [ClosedRange<Int>] = [1...1, 1...1, 2...2, 2...3, 3...4]
        let dials: [ClosedRange<Int>] = [1...1, 2...2, 2...3, 3...3, 3...4]
        let twistDials: [Int] = [1, 1, 1, 2, 2]
        let kinds: [[PolarDial]] = [[.amplitude, .twist], all, all, all, all]
        let listSizes: [ClosedRange<Int>] = [2...4, 2...3, 2...3, 2...3, 2...3]
        let maxAmplitude: [Int] = [4, 4, 4, 4, 3]
        let shards: [ClosedRange<Int>] = [0...0, 1...3, 1...4, 2...6, 2...8]
        let moves: [ClosedRange<Int>] = [1...3, 2...5, 3...7, 4...9, 5...12]
        let slack: [Int] = [4, 3, 3, 2, 2]
        for band in 0..<standard.shapes.count {
            let shape: PolarBandShape = standard.shapes[band]
            #expect(shape.lenses == lenses[band], "band \(band)")
            #expect(shape.dials == dials[band], "band \(band)")
            #expect(shape.twistDials == twistDials[band], "band \(band)")
            #expect(shape.kinds == kinds[band], "band \(band)")
            #expect(shape.listSizes == listSizes[band], "band \(band)")
            #expect(shape.maxAmplitude == maxAmplitude[band], "band \(band)")
            #expect(shape.shards == shards[band], "band \(band)")
            #expect(shape.halfWidth == 0...3, "band \(band)")
            #expect(shape.moves == moves[band], "band \(band)")
            #expect(shape.slack == slack[band], "band \(band)")
            #expect(shape.attempts >= 1 && shape.attempts <= 10_000, "band \(band)")
        }
        var ideas: [PolarIdea?] = []
        for recipe in standard.authored { ideas.append(recipe.idea) }
        let expected: [PolarIdea?] = Self.authoredIdeas
        #expect(ideas == expected)
        for index in 0..<standard.authored.count {
            let recipe: PolarRecipe = standard.authored[index]
            let note: String = recipe.note ?? ""
            #expect(!note.isEmpty && note.count <= Manifest.maxNoteLength, "\(note)")
            #expect(recipe.target.petals.count == recipe.lenses.count, "authored \(index)")
            #expect(recipe.target.amplitudes.count == recipe.lenses.count, "authored \(index)")
            #expect(recipe.target.twists.count == recipe.lenses.count, "authored \(index)")
            for lens in 0..<recipe.lenses.count where !recipe.lenses[lens].twistAdjustable {
                #expect(recipe.target.twists[lens] == recipe.lenses[lens].twist,
                        "authored \(index) fixed twist \(lens)")
            }
            #expect(recipe.start != recipe.target, "authored \(index)")
            #expect((0...10).contains(recipe.slack), "authored \(index)")
        }
    }
}
