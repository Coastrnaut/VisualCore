// PhasePrismCurriculumTests — feature R03-G08-03 T-R03G0803-012 (agent C) (FR-R03G0803-001 … 012;
// SC-R03G0803-001 … 007; clarifications 1 … 4 and the second-pass session; research D5 … D9;
// contracts/curriculum.md). The stored catalog (`PrismCurriculum.load()`, decoded once per process) is checked: 100
// entries, 20 per band in band order, ids pp-001 … pp-100; per level the solver finds the stored witness with exactly
// one solving setting in the whole space and a certificate that `PhasePrismReplay.verifyCertificate` re-checks to 1,
// the witness verifies with `PhasePrismReplay.verify`, its actions (`PhasePrismReplay.actions(for:)`: the turns, then
// a commit) played through `PhasePrismPlay` leave it solved at the target with moveCount ≤ budget, and the contrast
// breaks the crystal with the stored judgement; 0 duplicate fingerprints and geometry keys; on the levels of at most
// 4,096 settings a brute force with the public judgement finds exactly the target and `PuzzleValidator.certify` with
// `PhasePrismPuzzle` (uniqueness `.goal`) is valid with shortest == moveCount. The 10 authored recipes pass the
// compiler's acceptance on their own (one solving setting; moves 1, 2, 3, 4, 4, 5, 6, 7, 8, 10 as designed), lie
// within their band's shape and use their idea and no later one. Each band of the standard manifest is compiled once
// per process (a shared static per band; `PROBE curriculum-compile-seconds <s> band <b>`, no time assertion) and its
// entries encode byte for byte equal to the stored band; the stored file is the canonical encoding of what it decodes
// to; with `VC_WRITE_CURRICULUM=<path>` the full catalog is compiled and written there instead (the band comparisons
// are skipped). The digest equals a pinned constant ("RECORD" until two host runs agree; the test prints `PROBE
// curriculum-digest <value>`); another seed changes each band's first drawn recipe and no authored level; the first 2
// entries of each band are the authored recipes in order with idea and note, and no entry uses an idea before its
// introduction; generated moves never decrease within a band and band medians rise strictly; palettes and variety
// values equal `LevelVarietyPlanner.planCurriculum` of the variety specification of research D8; at least 6 refusals
// carry "r3-g08.curriculum"; a band with 1 attempt and an unreachable move range fails with `.exhausted`; seeds 0 and
// UInt64.max are accepted. Introduction indices: a harmonic dial can only be told apart through a chamber with an odd
// arm, so `arm` is in use from the band-3 opener (index 40) on, while its own authored level is index 41. Explicit
// types, plain loops, typed throws through `Result`.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PhasePrismCore

@Suite struct PhasePrismCurriculumTests {
    typealias Curriculum = PrismCurriculum
    typealias Manifest = PrismCurriculumManifest
    typealias Compiler = PhasePrismCompiler
    typealias Level = PhasePrismLevel
    typealias Entry = PrismCurriculumEntry
    typealias Puzzle = PhasePrismPuzzle
    typealias Replay = PhasePrismReplay
    typealias Crystal = PhasePrismCrystal
    typealias Play = PhasePrismPlay

    /// The pinned catalog digest ("RECORD" until the writing run and two host runs agree, T-R03G0803-015).
    static let pinnedDigest: String = "eff1263751797ad1d46ef0b802ba9da458e011befcf5c16555fbcd3b2b8d6279"
    /// The variety palettes of research D8, in planner order.
    static let paletteOrder: [String] = ["quartz", "amethyst", "citrine", "opal", "sapphire"]
    /// The variety ranges of research D8.
    static let varietyRanges: [String: ClosedRange<Double>] = [
        "glow": 0.6...1.0, "beadPulse": 0.8...1.2, "facetSheen": 0.85...1.15,
    ]
    /// The first catalog index that may use each idea (spec "Ideas"; `arm` with the harmonic dial, see the header).
    static let introductions: [PrismIdea: Int] = [
        .beads: 0, .turnBack: 1, .trap: 20, .fixedChamber: 21, .harmonicDial: 40, .arm: 40, .twoPackets: 60,
        .sharedChamber: 61, .wideCrystal: 80,
    ]
    /// The catalog index of the authored level tagged with each idea.
    static let taughtAt: [PrismIdea: Int] = [
        .beads: 0, .turnBack: 1, .trap: 20, .fixedChamber: 21, .harmonicDial: 40, .arm: 41, .twoPackets: 60,
        .sharedChamber: 61, .wideCrystal: 80, .practice: 81,
    ]
    /// The idea each band's `practice` level would repeat (band 5's practice repeats `wideCrystal`).
    static let bandIdeas: [PrismIdea] = [.turnBack, .fixedChamber, .arm, .sharedChamber, .wideCrystal]
    /// The moves of the authored recipes, as designed (research D7).
    static let authoredMoves: [Int] = [1, 2, 3, 4, 4, 5, 6, 7, 8, 10]
    /// The changed variables of the authored witnesses, as designed.
    static let authoredChanged: [Int] = [1, 2, 2, 2, 3, 3, 3, 4, 5, 6]
    /// The setting counts of the authored levels, as designed.
    static let authoredSpace: [Int] = [4, 16, 16, 16, 32, 48, 256, 192, 768, 2_048]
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

    /// Compiles `band` of the standard manifest (`compileDetailed`, whose entries are `compileBand`'s), printing
    /// `PROBE curriculum-compile-seconds <s> band <band>`.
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

    /// The variety specification of research D8 (scope "r03-g08", ranges in the research's order).
    static func varietySpec() throws -> VarietySpec {
        let glow: VarietyRange = try VarietyRange(name: "glow", lower: 0.6, upper: 1.0)
        let beadPulse: VarietyRange = try VarietyRange(name: "beadPulse", lower: 0.8, upper: 1.2)
        let facetSheen: VarietyRange = try VarietyRange(name: "facetSheen", lower: 0.85, upper: 1.15)
        return try VarietySpec(scope: "r03-g08", palettes: paletteOrder, ranges: [glow, beadPulse, facetSheen])
    }

    // MARK: Helpers

    /// The id of catalog index `index`: "pp-" and index + 1 in three digits.
    static func levelID(_ index: Int) -> String {
        CurriculumText.levelID(prefix: "pp", index: index)
    }

    /// The witness stored in `entry`, as `PhasePrismReplay.verify` and the compiler's `ideas` take it.
    static func witness(_ entry: Entry) -> PrismWitness {
        PrismWitness(target: entry.target, moves: entry.moves, changedVariables: entry.changedVariables,
                     solutionCount: entry.solutionCount, work: 0, contrast: entry.contrast, certificate: nil,
                     contradictsFlag: false)
    }

    /// The largest turn count between two boards of `level`: 2 per adjustable chamber plus ⌊|allowed| / 2⌋ per
    /// adjustable packet.
    static func largestDistance(_ level: Level) -> Int {
        var total: Int = 0
        for variable in Crystal.variables(level) {
            switch variable {
            case .chamber: total += 2
            case .harmonic(let packet): total += level.packets[packet].allowed.count / 2
            }
        }
        return total
    }

    /// Every setting the public judgement solves, over all domain values of the variables in odometer order (last
    /// variable fastest), fixed dials at their start. Cost: one judgement per setting; call only below
    /// ``bruteForceCap``.
    static func bruteForce(_ level: Level) -> [PrismSetting] {
        let variables: [PrismVariable] = Crystal.variables(level)
        var sizes: [Int] = []
        for variable in variables { sizes.append(Crystal.domain(level, variable).count) }
        var values: [Int] = [Int](repeating: 0, count: variables.count)
        var found: [PrismSetting] = []
        for _ in 0..<level.settingCount {
            if let setting = Crystal.setting(level, values: values), Crystal.judge(level, setting) == .solved {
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

    /// The numbers of adjustable and fixed chambers of `recipe`.
    static func chamberCounts(_ recipe: PrismRecipe) -> (adjustable: Int, fixed: Int) {
        var adjustable: Int = 0
        for chamber in recipe.chambers where chamber.adjustable { adjustable += 1 }
        return (adjustable, recipe.chambers.count - adjustable)
    }

    /// The refusal `body` throws, or nil when it succeeds.
    static func refusal(_ body: () throws(PrismCurriculumError) -> Void) -> PrismCurriculumError? {
        let result: Result<Void, PrismCurriculumError> = Result { () throws(PrismCurriculumError) in
            try body()
        }
        switch result {
        case .success: return nil
        case .failure(let error): return error
        }
    }

    /// The manifest of the standard seed with `shapes`, `authored` and `id`, or its refusal.
    static func refusal(shapes: [PrismBandShape], authored: [PrismRecipe],
                        id: String = "phase-prism") -> PrismCurriculumError? {
        refusal { () throws(PrismCurriculumError) in
            _ = try Manifest(id: id, seed: 1, shapes: shapes, authored: authored)
        }
    }

    /// `shape` with other values (nil keeps the shape's own).
    static func reshaped(_ shape: PrismBandShape, name: String? = nil, lanes: ClosedRange<Int>? = nil,
                         layers: ClosedRange<Int>? = nil, packets: ClosedRange<Int>? = nil,
                         dials: ClosedRange<Int>? = nil, dialSize: ClosedRange<Int>? = nil,
                         adjustable: ClosedRange<Int>? = nil, fixed: ClosedRange<Int>? = nil, maxArm: Int? = nil,
                         beads: ClosedRange<Int>? = nil, traps: ClosedRange<Int>? = nil,
                         moves: ClosedRange<Int>? = nil, slack: Int? = nil, attempts: Int? = nil) -> PrismBandShape {
        PrismBandShape(name: name ?? shape.name, lanes: lanes ?? shape.lanes, layers: layers ?? shape.layers,
                       packets: packets ?? shape.packets, dials: dials ?? shape.dials,
                       dialSize: dialSize ?? shape.dialSize, adjustable: adjustable ?? shape.adjustable,
                       fixed: fixed ?? shape.fixed, maxArm: maxArm ?? shape.maxArm, beads: beads ?? shape.beads,
                       traps: traps ?? shape.traps, moves: moves ?? shape.moves, slack: slack ?? shape.slack,
                       attempts: attempts ?? shape.attempts)
    }

    /// `recipe` with other parts (nil keeps the recipe's own).
    static func rebuilt(_ recipe: PrismRecipe, chambers: [PrismChamber]? = nil, traps: [PrismFacet]? = nil,
                        target: PrismSetting? = nil, slack: Int? = nil, idea: PrismIdea?? = nil,
                        note: String?? = nil) -> PrismRecipe {
        PrismRecipe(lanes: recipe.lanes, layers: recipe.layers, chambers: chambers ?? recipe.chambers,
                    packets: recipe.packets, traps: traps ?? recipe.traps, target: target ?? recipe.target,
                    slack: slack ?? recipe.slack, idea: idea ?? recipe.idea, note: note ?? recipe.note)
    }

    /// `recipe`'s chambers with every start phase set to the target's (so the start equals the target).
    static func startingAtTarget(_ recipe: PrismRecipe) -> [PrismChamber] {
        var list: [PrismChamber] = []
        for index in 0..<recipe.chambers.count {
            let chamber: PrismChamber = recipe.chambers[index]
            list.append(PrismChamber(lane: chamber.lane, layer: chamber.layer, arm: chamber.arm,
                                     phase: recipe.target.phases[index], adjustable: chamber.adjustable))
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

    /// Whether any turn of `moves` has direction −1.
    static func turnsBack(_ moves: [PrismMove]) -> Bool {
        for move in moves where move.direction == -1 { return true }
        return false
    }

    // MARK: Authored recipes (research D7)

    @Test(arguments: 0..<10) func authoredRecipePassesTheChecks(index: Int) throws {
        let recipe: PrismRecipe = Manifest.standard.authored[index]
        let band: Int = index / Manifest.authoredPerBand
        let catalogIndex: Int = band * Manifest.perBand + index % Manifest.authoredPerBand
        let level: Level = try Compiler.level(from: recipe, id: Self.levelID(catalogIndex), budget: Self.budgetCap)
        let accepted: Result<PrismWitness, CurriculumRejection> = Compiler.accept(
            level, target: recipe.target, moves: 1...Self.budgetCap, slack: recipe.slack)
        guard case .success(let witness) = accepted else {
            Issue.record("authored \(index) refused: \(accepted)")
            return
        }
        #expect(witness.solutionCount == 1, "authored \(index)")
        #expect(witness.target == recipe.target, "authored \(index)")
        #expect(level.startSetting == recipe.start, "authored \(index)")
        #expect(witness.moveCount == Self.authoredMoves[index], "authored \(index) moves \(witness.moves)")
        #expect(witness.changedVariables == Self.authoredChanged[index], "authored \(index)")
        #expect(level.settingCount == Self.authoredSpace[index], "authored \(index)")
        #expect(witness.moveCount + recipe.slack <= Self.budgetCap, "authored \(index)")
        #expect(witness.contrast != nil, "authored \(index)")
        let certificate: ProductRefutation = try #require(witness.certificate, "authored \(index)")
        #expect(try Replay.verifyCertificate(level, certificate) == 1, "authored \(index)")
        #expect(level.settingCount <= Self.bruteForceCap, "authored \(index)")
        let solutions: [PrismSetting] = Self.bruteForce(level)
        let expected: [PrismSetting] = [recipe.target]
        #expect(solutions == expected, "authored \(index)")
        print("PROBE curriculum-authored \(index) moves \(witness.moveCount) solutions \(witness.solutionCount) "
              + "work \(witness.work) certificate \(certificate.entries.count)")

        let used: Set<PrismIdea> = Compiler.ideas(level, witness: witness)
        let taught: PrismIdea = try #require(Self.taughtIdea(recipe, band: band))
        #expect(used.contains(taught), "authored \(index) does not use \(taught): \(used)")
        #expect(used.contains(.beads), "authored \(index)")
        for idea in used where idea != .practice {
            let introduced: Int = Self.introductions[idea] ?? Int.max
            #expect(introduced <= catalogIndex, "authored \(index) uses \(idea) before \(introduced)")
        }
        // The first crystal only turns forward; the second needs a turn back.
        if index == 0 { #expect(!Self.turnsBack(witness.moves), "authored 0 turns back: \(witness.moves)") }
        if index == 1 { #expect(Self.turnsBack(witness.moves), "authored 1 does not turn back") }

        // Each authored recipe lies within its band's shape and uses its slack.
        let shape: PrismBandShape = Manifest.standard.shapes[band]
        #expect(shape.lanes.contains(recipe.lanes), "authored \(index)")
        #expect(shape.layers.contains(recipe.layers), "authored \(index)")
        #expect(shape.packets.contains(recipe.packets.count), "authored \(index)")
        var dials: Int = 0
        for packet in recipe.packets {
            #expect(shape.beads.contains(packet.beads.count), "authored \(index)")
            if packet.isAdjustable {
                dials += 1
                #expect(shape.dialSize.contains(packet.allowed.count), "authored \(index)")
            }
        }
        #expect(shape.dials.contains(dials), "authored \(index)")
        let counts: (adjustable: Int, fixed: Int) = Self.chamberCounts(recipe)
        #expect(shape.adjustable.contains(counts.adjustable), "authored \(index)")
        #expect(shape.fixed.contains(counts.fixed), "authored \(index)")
        for chamber in recipe.chambers { #expect(chamber.arm <= shape.maxArm, "authored \(index)") }
        #expect(shape.traps.contains(recipe.traps.count), "authored \(index)")
        #expect(shape.moves.contains(witness.moveCount), "authored \(index)")
        #expect(recipe.slack == shape.slack, "authored \(index)")
    }

    // MARK: Catalog (SC-001, SC-003)

    @Test func catalogShapeAndIDs() throws {
        let catalog: Curriculum = try Self.catalog()
        #expect(catalog.id == "phase-prism")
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
            #expect(entry.solutionCount == 1, "\(entry.level.id)")
            #expect(!entry.level.certifiedImpossible, "\(entry.level.id)")
        }
        #expect(Self.levelID(0) == "pp-001")
        #expect(Self.levelID(99) == "pp-100")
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

        let result: PrismSolverResult = try PhasePrismSolver.solve(level, budget: Compiler.workBudget)
        guard case .solved(let solved) = result else {
            Issue.record("\(id) does not solve: \(result)")
            return
        }
        #expect(solved.solutionCount == 1, "\(id)")
        #expect(solved.target == entry.target, "\(id)")
        #expect(solved.moves == entry.moves, "\(id)")
        #expect(solved.changedVariables == entry.changedVariables, "\(id)")
        #expect(solved.contrast == entry.contrast, "\(id)")
        let certificate: ProductRefutation = try #require(solved.certificate, "\(id) has no certificate")
        #expect(try Replay.verifyCertificate(level, certificate) == 1, "\(id)")

        #expect(Replay.verify(level, witness: Self.witness(entry)), "\(id)")
        #expect(entry.moveCount <= level.budget, "\(id)")
        let slack: Int = entry.idea == nil
            ? Manifest.standard.shapes[entry.band].slack
            : Manifest.standard.authored[entry.band * Manifest.authoredPerBand + index % Manifest.perBand].slack
        #expect(level.budget == min(Self.budgetCap, entry.moveCount + slack), "\(id)")

        // The witness actions (turns, then a commit) played through the public play.
        var play: Play = Play(level: level)
        let actions: [PhasePrismAction] = Replay.actions(for: Self.witness(entry))
        #expect(actions.count == entry.moveCount + 1, "\(id)")
        for action in actions {
            if case .failure(let rejection) = play.apply(action) {
                Issue.record("\(id) refuses \(action): \(rejection)")
            }
        }
        #expect(play.state.outcome == .solved, "\(id)")
        #expect(play.state.setting == entry.target, "\(id)")
        #expect(play.state.moves == entry.moveCount, "\(id)")

        let contrast: PrismContrast = try #require(entry.contrast, "\(id) has no contrast")
        let puzzle: Puzzle = Puzzle(level: level)
        let moved: PrismSetting = try #require(puzzle.apply(contrast.move, to: entry.target), "\(id)")
        let judgement: PrismJudgement = Crystal.physicalJudge(level, moved)
        #expect(judgement != .solved, "\(id)")
        #expect(judgement == contrast.reason, "\(id)")
    }

    /// Spec SC-002: the brute force and `PuzzleValidator.certify` on every level of at most 4,096 settings.
    @Test(arguments: 0..<100) func bruteForceAndCertify(index: Int) throws {
        let catalog: Curriculum = try Self.catalog()
        try #require(index < catalog.entries.count)
        let entry: Entry = catalog.entries[index]
        let level: Level = entry.level
        guard level.settingCount <= Self.bruteForceCap else { return }

        let solutions: [PrismSetting] = Self.bruteForce(level)
        let expected: [PrismSetting] = [entry.target]
        #expect(solutions == expected, "\(level.id): solving settings \(solutions)")

        // Every board lies within the largest distance of the start, so this depth covers every board.
        let puzzle: Puzzle = Puzzle(level: level)
        let depth: Int = max(1, Self.largestDistance(level))
        let branching: Int = max(1, 2 * Crystal.variables(level).count)
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: depth, maxBranching: branching,
                                                        nodeBudget: 1_000_000)
        let puzzleLevel: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(
            rulesID: puzzle.rulesID, start: puzzle.start, solution: entry.moves, uniqueness: .goal, budget: budget)
        let certificate: PuzzleCertificate = PuzzleValidator.certify(puzzleLevel, rules: puzzle)
        #expect(certificate.verdict == .valid, "\(level.id)")
        #expect(certificate.shortest == entry.moveCount, "\(level.id)")
        #expect(certificate.solvedStates == 1, "\(level.id)")
    }

    /// How many levels the brute force reaches (bands 1–4 all; band 5 up to 16,384 settings, spec "Band shapes").
    @Test func bruteForceCoverage() throws {
        let catalog: Curriculum = try Self.catalog()
        var covered: Int = 0
        var largest: Int = 0
        for entry in catalog.entries {
            let count: Int = entry.level.settingCount
            largest = max(largest, count)
            if count <= Self.bruteForceCap { covered += 1 }
            if entry.band < 4 { #expect(count <= Self.bruteForceCap, "\(entry.level.id) settings \(count)") }
            #expect(count <= 16_384, "\(entry.level.id) settings \(count)")
        }
        print("PROBE curriculum-brute-force-levels \(covered) largest \(largest)")
        #expect(covered >= 4 * Manifest.perBand + Manifest.authoredPerBand)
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
            var phases: [String] = []
            for phase in entry.target.phases { phases.append(String(phase)) }
            var harmonics: [String] = []
            for harmonic in entry.target.harmonics { harmonics.append(String(harmonic)) }
            text += "\(entry.level.fingerprint) \(entry.moveCount) " + phases.joined(separator: ",") + " "
                + harmonics.joined(separator: ",") + "\n"
        }
        #expect(catalog.digest == StableHash.sha256Hex(Array(text.utf8)))
        let entry: Entry = try #require(catalog.entries.first)
        let line: String = Curriculum.digestLine(entry)
        #expect(line.hasPrefix(entry.level.fingerprint + " " + String(entry.moveCount) + " "))
        #expect(line.split(separator: " ").count == 4)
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
        // compileBand returns the same entries as the detailed compilation (it is `compileDetailed(…).entries`);
        // checked on bands 1–4 only, since band 5 costs most of the suite's time (T-R03G0803-023).
        if band < 4 {
            let plain: [Entry] = try Compiler.compileBand(Manifest.standard, band: band)
            #expect(plain == fresh, "band \(band)")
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
                let note: String = entry.note ?? ""
                #expect(!note.isEmpty && note.count <= Manifest.maxNoteLength, "\(entry.level.id)")
                let rebuilt: Level = try Compiler.level(from: recipe, id: entry.level.id, budget: entry.level.budget)
                #expect(rebuilt == entry.level, "\(entry.level.id)")
                #expect(entry.target == recipe.target, "\(entry.level.id)")
                #expect(entry.level.startSetting == recipe.start, "\(entry.level.id)")
                #expect(entry.level.budget == min(Self.budgetCap, entry.moveCount + recipe.slack),
                        "\(entry.level.id)")
                #expect(entry.level.startSetting != entry.target, "\(entry.level.id)")
            }
        }
    }

    @Test func noIdeaBeforeItsIntroduction() throws {
        let catalog: Curriculum = try Self.catalog()
        for (idea, index) in Self.taughtAt {
            #expect(catalog.entries[index].idea == idea, "\(idea) is taught at \(index)")
        }
        for entry in catalog.entries {
            let used: Set<PrismIdea> = Compiler.ideas(entry.level, witness: Self.witness(entry))
            #expect(used.contains(.beads), "\(entry.level.id)")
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
            let shape: PrismBandShape = Manifest.standard.shapes[band]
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
        let shapes: [PrismBandShape] = standard.shapes
        let authored: [PrismRecipe] = standard.authored
        var shapes4: [PrismBandShape] = shapes
        shapes4.removeLast()
        var authored9: [PrismRecipe] = authored
        authored9.removeLast()

        var shapeCases: [([PrismBandShape], PrismCurriculumError)] = []
        var changed: [PrismBandShape] = shapes
        changed[0] = Self.reshaped(shapes[0], name: "")
        shapeCases.append((changed, .shape(band: 0, reason: "name")))
        changed = shapes
        changed[0] = Self.reshaped(shapes[0], name: String(repeating: "b", count: 33))
        shapeCases.append((changed, .shape(band: 0, reason: "name")))
        changed = shapes
        changed[0] = Self.reshaped(shapes[0], lanes: 1...3)
        shapeCases.append((changed, .shape(band: 0, reason: "lanes")))
        changed = shapes
        changed[0] = Self.reshaped(shapes[0], layers: 2...9)
        shapeCases.append((changed, .shape(band: 0, reason: "layers")))
        changed = shapes
        changed[1] = Self.reshaped(shapes[1], packets: 1...4)
        shapeCases.append((changed, .shape(band: 1, reason: "packets")))
        // Band 1 has one packet, so it cannot hold two harmonic dials.
        changed = shapes
        changed[0] = Self.reshaped(shapes[0], dials: 0...2)
        shapeCases.append((changed, .shape(band: 0, reason: "dials")))
        changed = shapes
        changed[2] = Self.reshaped(shapes[2], dialSize: 1...3)
        shapeCases.append((changed, .shape(band: 2, reason: "dialSize")))
        changed = shapes
        changed[2] = Self.reshaped(shapes[2], adjustable: 0...4)
        shapeCases.append((changed, .shape(band: 2, reason: "adjustable")))
        changed = shapes
        changed[2] = Self.reshaped(shapes[2], adjustable: 2...9)
        shapeCases.append((changed, .shape(band: 2, reason: "adjustable")))
        changed = shapes
        changed[3] = Self.reshaped(shapes[3], fixed: 1...17)
        shapeCases.append((changed, .shape(band: 3, reason: "fixed")))
        changed = shapes
        changed[3] = Self.reshaped(shapes[3], maxArm: 2)
        shapeCases.append((changed, .shape(band: 3, reason: "maxArm")))
        changed = shapes
        changed[3] = Self.reshaped(shapes[3], beads: 0...3)
        shapeCases.append((changed, .shape(band: 3, reason: "beads")))
        changed = shapes
        changed[4] = Self.reshaped(shapes[4], traps: 3...13)
        shapeCases.append((changed, .shape(band: 4, reason: "traps")))
        changed = shapes
        changed[1] = Self.reshaped(shapes[1], moves: 3...33)
        shapeCases.append((changed, .shape(band: 1, reason: "moves")))
        changed = shapes
        changed[4] = Self.reshaped(shapes[4], slack: 11)
        shapeCases.append((changed, .shape(band: 4, reason: "slack")))
        changed = shapes
        changed[0] = Self.reshaped(shapes[0], attempts: 0)
        shapeCases.append((changed, .shape(band: 0, reason: "attempts")))
        changed = shapes
        changed[4] = Self.reshaped(shapes[4], attempts: 10_001)
        shapeCases.append((changed, .shape(band: 4, reason: "attempts")))

        var recipeCases: [([PrismRecipe], PrismCurriculumError)] = []
        var edited: [PrismRecipe] = authored
        let tooLong: String? = String(repeating: "n", count: 81)
        edited[0] = Self.rebuilt(authored[0], note: .some(tooLong))
        recipeCases.append((edited, .recipe(index: 0, reason: "note")))
        edited = authored
        let empty: String? = ""
        edited[1] = Self.rebuilt(authored[1], note: .some(empty))
        recipeCases.append((edited, .recipe(index: 1, reason: "note")))
        edited = authored
        let missingNote: String? = nil
        edited[5] = Self.rebuilt(authored[5], note: .some(missingNote))
        recipeCases.append((edited, .recipe(index: 5, reason: "note")))
        edited = authored
        edited[2] = Self.rebuilt(authored[2], chambers: Self.startingAtTarget(authored[2]))
        recipeCases.append((edited, .recipe(index: 2, reason: "start")))
        // Authored 0 at phase 0: the light stays on lane 1 and the bead on lane 0 stays dark.
        edited = authored
        edited[0] = Self.rebuilt(authored[0], target: PrismSetting(phases: [0], harmonics: [1]))
        recipeCases.append((edited, .recipe(index: 0, reason: "target")))
        edited = authored
        edited[0] = Self.rebuilt(authored[0], target: PrismSetting(phases: [4], harmonics: [1]))
        recipeCases.append((edited, .recipe(index: 0, reason: "target")))
        // Authored 3's fixed chamber (index 2) is at phase 3; a target that turns it is not a board.
        edited = authored
        edited[3] = Self.rebuilt(authored[3], target: PrismSetting(phases: [1, 0, 2], harmonics: [1]))
        recipeCases.append((edited, .recipe(index: 3, reason: "target")))
        // Authored 4's packet allows harmonics 1 and 3 only.
        edited = authored
        edited[4] = Self.rebuilt(authored[4], target: PrismSetting(phases: authored[4].target.phases,
                                                                    harmonics: [2]))
        recipeCases.append((edited, .recipe(index: 4, reason: "target")))
        edited = authored
        var armed: [PrismChamber] = authored[5].chambers
        let first: PrismChamber = armed[0]
        armed[0] = PrismChamber(lane: first.lane, layer: first.layer, arm: 4, phase: first.phase,
                                adjustable: first.adjustable)
        edited[5] = Self.rebuilt(authored[5], chambers: armed)
        recipeCases.append((edited, .recipe(index: 5, reason: "r3-g08.arm")))
        // A trap on authored 2's bead.
        edited = authored
        edited[2] = Self.rebuilt(authored[2], traps: [PrismFacet(layer: 2, lane: 1), PrismFacet(layer: 3, lane: 1)])
        recipeCases.append((edited, .recipe(index: 2, reason: "r3-g08.trap")))
        edited = authored
        edited[3] = Self.rebuilt(authored[3], slack: 11)
        recipeCases.append((edited, .recipe(index: 3, reason: "slack")))
        edited = authored
        let missingIdea: PrismIdea? = nil
        edited[4] = Self.rebuilt(authored[4], idea: .some(missingIdea))
        recipeCases.append((edited, .recipe(index: 4, reason: "idea")))

        var cases: [(PrismCurriculumError?, PrismCurriculumError)] = []
        cases.append((Self.refusal(shapes: shapes, authored: authored, id: "Phase_Prism"), .manifest("id")))
        cases.append((Self.refusal(shapes: shapes, authored: authored, id: ""), .manifest("id")))
        cases.append((Self.refusal(shapes: shapes, authored: authored, id: String(repeating: "p", count: 65)),
                      .manifest("id")))
        cases.append((Self.refusal(shapes: shapes4, authored: authored), .manifest("shapes")))
        cases.append((Self.refusal(shapes: shapes, authored: authored9), .manifest("authored")))
        for (list, expected) in shapeCases {
            cases.append((Self.refusal(shapes: list, authored: authored), expected))
        }
        for (list, expected) in recipeCases {
            cases.append((Self.refusal(shapes: shapes, authored: list), expected))
        }

        #expect(cases.count >= 6)
        for (found, expected) in cases {
            #expect(found == expected)
            #expect(found?.reasonCode == "r3-g08.curriculum")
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
        let inputs: [(Data, PrismCurriculumError)] = [
            (schemaTwo, .schema(2)), (tampered, .digest), (shortSeed, .resource), (upperSeed, .resource),
            (malformed, .resource), (placeholder, .resource),
        ]
        for (data, expected) in inputs {
            let found: PrismCurriculumError? = Self.refusal { () throws(PrismCurriculumError) in
                _ = try Curriculum.decode(data)
            }
            #expect(found == expected)
            #expect(found?.reasonCode == "r3-g08.curriculum")
        }
        let accepted: PrismCurriculumError? = Self.refusal { () throws(PrismCurriculumError) in
            _ = try Curriculum.decode(empty.encoded())
        }
        #expect(accepted == nil)
    }

    /// A stored entry whose level is noncanonical or out of range, or whose move row, move count, contrast text or
    /// idea is malformed, is refused as `resource`.
    @Test func malformedStoredEntriesAreRefused() throws {
        let catalog: Curriculum = try Self.catalog()
        let entry: Entry = try #require(catalog.entries.first)
        let single: Curriculum = Curriculum(id: catalog.id, seed: catalog.seed, entries: [entry], rejections: [:])
        let text: String = String(decoding: single.encoded(), as: UTF8.self)
        var bad: [String] = []

        let move: PrismMove = try #require(entry.moves.first)
        let variable: String = Curriculum.variableText(move.variable)
        let row: String = "\"moves\":[[\"\(variable)\",\(move.direction)]"
        #expect(text.contains(row))
        bad.append(text.replacingOccurrences(of: row, with: "\"moves\":[[\"lens.0\",\(move.direction)]"))
        bad.append(text.replacingOccurrences(of: row, with: "\"moves\":[[\"\(variable)0\",\(move.direction)]"))
        bad.append(text.replacingOccurrences(of: row, with: "\"moves\":[[\"\(variable)\",2]"))
        bad.append(text.replacingOccurrences(of: row, with: "\"moves\":[[\"\(variable)\"]"))
        bad.append(text.replacingOccurrences(of: row, with: "\"moves\":[[\"\(variable)\",\(move.direction),0]"))

        let count: String = "\"moveCount\":\(entry.moveCount),"
        #expect(text.contains(count))
        bad.append(text.replacingOccurrences(of: count, with: "\"moveCount\":\(entry.moveCount + 1),"))

        let idea: String = "\"idea\":\"" + (entry.idea?.rawValue ?? "") + "\""
        #expect(text.contains(idea))
        bad.append(text.replacingOccurrences(of: idea, with: "\"idea\":\"prisms\""))

        if let contrast = entry.contrast {
            // `CanonicalJSON.encoder` escapes each "/" with a backslash (Foundation's default).
            let escaped: String = contrast.reason.canonicalText.replacingOccurrences(of: "/", with: "\\/")
            let reason: String = "\"reason\":\"" + escaped + "\""
            #expect(text.contains(reason))
            bad.append(text.replacingOccurrences(of: reason, with: "\"reason\":\"solved\""))
        }

        // A level object with an unknown key re-encodes to bytes the level decoder calls noncanonical.
        let levelStart: String = "\"level\":{\"budget\":"
        #expect(text.contains(levelStart))
        bad.append(text.replacingOccurrences(of: levelStart, with: "\"level\":{\"aaa\":0,\"budget\":"))
        // A level of 7 lanes is refused by the level rules.
        let lanes: String = "\"lanes\":\(entry.level.lanes),"
        #expect(text.contains(lanes))
        bad.append(text.replacingOccurrences(of: lanes, with: "\"lanes\":7,"))

        for corrupted in bad {
            #expect(corrupted != text)
            // The entry checks run before the digest check, so each corruption is refused as `resource`.
            let found: PrismCurriculumError? = Self.refusal { () throws(PrismCurriculumError) in
                _ = try Curriculum.decode(Data(corrupted.utf8))
            }
            #expect(found == .resource, "\(String(describing: found))")
        }
        let intact: PrismCurriculumError? = Self.refusal { () throws(PrismCurriculumError) in
            _ = try Curriculum.decode(Data(text.utf8))
        }
        #expect(intact == nil)
    }

    @Test func storedTextRoundTrips() {
        let variables: [PrismVariable] = [.chamber(0), .chamber(12), .harmonic(packet: 2)]
        for variable in variables {
            let text: String = Curriculum.variableText(variable)
            #expect(Curriculum.variable(text: text) == variable, "\(text)")
        }
        #expect(Curriculum.variableText(.chamber(3)) == "chamber.3")
        #expect(Curriculum.variableText(.harmonic(packet: 1)) == "harmonic.1")
        let badVariables: [String] = ["", "chamber", "chamber.", "chamber.01", "chamber.-1", "chamber.1.2",
                                      "Chamber.1", "harmonic.+1", "lens.0", "harmonic"]
        for text in badVariables { #expect(Curriculum.variable(text: text) == nil, "\(text)") }
        #expect(Curriculum.move(variable: "chamber.0", direction: 1)
                == PrismMove(variable: .chamber(0), direction: 1))
        #expect(Curriculum.move(variable: "harmonic.2", direction: -1)
                == PrismMove(variable: .harmonic(packet: 2), direction: -1))
        #expect(Curriculum.move(variable: "chamber.0", direction: 0) == nil)
        #expect(Curriculum.move(variable: "chamber.0", direction: 2) == nil)
        #expect(Curriculum.move(variable: "chamber.0", direction: -2) == nil)

        let judgements: [PrismJudgement] = [
            .beadDim(packet: 0, layer: 2, lane: 1, numerator: 8, denominator: 16),
            .beadDim(packet: 2, layer: 8, lane: 5, numerator: 0, denominator: 65_536),
            .trapLit(trap: 3, packet: 1, numerator: 4, denominator: 64),
        ]
        for judgement in judgements {
            #expect(Curriculum.judgement(text: judgement.canonicalText) == judgement, "\(judgement.canonicalText)")
        }
        let badJudgements: [String] = ["", "solved", "impossible", "beadDim", "beadDim:", "beadDim:0,2,1,8",
                                       "beadDim:0,2,8/16", "beadDim:0,2,1,08/16", "trapLit:3,1,1,4/64",
                                       "trapLit:3,1,4/", "trapLit:3,-1,4/64", "BeadDim:0,2,1,8/16",
                                       "beadDim:0,2,1,8/16/2", "trapLit:3:1,4/64"]
        for text in badJudgements { #expect(Curriculum.judgement(text: text) == nil, "\(text)") }
    }

    /// An authored recipe that passes the manifest but not the compiler's checks refuses the whole band: authored 2
    /// without its trap has 4 solving settings (its two chambers then act through their phase sum).
    @Test func failingAuthoredRecipeRefusesTheBand() throws {
        let standard: Manifest = Manifest.standard
        var authored: [PrismRecipe] = standard.authored
        authored[2] = Self.rebuilt(authored[2], traps: [])
        let manifest: Manifest = try Manifest(id: standard.id, seed: standard.seed, shapes: standard.shapes,
                                              authored: authored)
        let found: PrismCurriculumError? = Self.refusal { () throws(PrismCurriculumError) in
            _ = try Compiler.compileBand(manifest, band: 1)
        }
        #expect(found == .recipe(index: 2, reason: "ambiguous"))
        #expect(found?.reasonCode == "r3-g08.curriculum")
    }

    @Test func oneAttemptBandIsExhausted() throws {
        let standard: Manifest = Manifest.standard
        var shapes: [PrismBandShape] = standard.shapes
        // At most 2 adjustable chambers of 2 turns each: no start lies 25 … 30 turns from a target.
        shapes[0] = Self.reshaped(shapes[0], moves: 25...30, attempts: 1)
        let manifest: Manifest = try Manifest(id: standard.id, seed: standard.seed, shapes: shapes,
                                              authored: standard.authored)
        let found: PrismCurriculumError? = Self.refusal { () throws(PrismCurriculumError) in
            _ = try Compiler.compileBand(manifest, band: 0)
        }
        #expect(found?.reasonCode == "r3-g08.curriculum")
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

    /// A band index outside the manifest is refused before any work.
    @Test func bandOutsideTheManifestIsRefused() {
        let found: PrismCurriculumError? = Self.refusal { () throws(PrismCurriculumError) in
            _ = try Compiler.compileBand(Manifest.standard, band: Manifest.bandCount)
        }
        #expect(found == .shape(band: Manifest.bandCount, reason: "band"))
        #expect(found?.reasonCode == "r3-g08.curriculum")
    }

    /// A geometry key repeated across bands refuses the whole compilation with the later level.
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
        #expect(found?.reasonCode == "r3-g08.curriculum")
        let expected: PrismCurriculumError = .exhausted(band: 1, level: Manifest.perBand, rejections: ["duplicate": 1])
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
            let decoded: Result<Curriculum, PrismCurriculumError> = Result { () throws(PrismCurriculumError) in
                try Curriculum.decode(catalog.encoded())
            }
            #expect((try? decoded.get()) == catalog)
        }
    }

    @Test func standardManifestShape() {
        let standard: Manifest = Manifest.standard
        #expect(standard.id == "phase-prism")
        #expect(standard.seed == 0x5048_5052_4953_4D31)
        #expect(Curriculum.schema == 1)
        #expect(Curriculum.resourceName == "PhasePrismCurriculum")
        #expect(Manifest.perBand == 20)
        #expect(Manifest.authoredPerBand == 2)
        #expect(standard.shapes.count == 5)
        #expect(standard.authored.count == 10)
        var names: [String] = []
        for shape in standard.shapes { names.append(shape.name) }
        let expectedNames: [String] = ["first-light", "traps", "harmonics", "two-packets", "wide-crystals"]
        #expect(names == expectedNames)
        // The spec's band table after the planning narrowing (research D6).
        let lanes: [ClosedRange<Int>] = [2...3, 3...4, 3...4, 4...5, 5...6]
        let layers: [ClosedRange<Int>] = [2...3, 3...4, 4...5, 5...6, 6...8]
        let packets: [ClosedRange<Int>] = [1...1, 1...1, 1...1, 2...2, 2...3]
        let dials: [ClosedRange<Int>] = [0...0, 0...0, 1...1, 0...1, 1...2]
        let dialSize: [ClosedRange<Int>] = [2...2, 2...2, 2...3, 2...3, 2...4]
        let adjustable: [ClosedRange<Int>] = [1...2, 2...3, 2...4, 3...5, 4...5]
        let fixed: [ClosedRange<Int>] = [0...0, 0...2, 0...2, 1...3, 1...4]
        let maxArm: [Int] = [0, 0, 3, 3, 3]
        let beads: [ClosedRange<Int>] = [1...2, 1...3, 2...3, 2...3, 2...4]
        let traps: [ClosedRange<Int>] = [0...0, 1...2, 1...3, 2...4, 3...6]
        let moves: [ClosedRange<Int>] = [1...2, 3...5, 3...7, 4...9, 5...12]
        let slack: [Int] = [4, 3, 3, 2, 2]
        for band in 0..<standard.shapes.count {
            let shape: PrismBandShape = standard.shapes[band]
            #expect(shape.lanes == lanes[band], "band \(band)")
            #expect(shape.layers == layers[band], "band \(band)")
            #expect(shape.packets == packets[band], "band \(band)")
            #expect(shape.dials == dials[band], "band \(band)")
            #expect(shape.dialSize == dialSize[band], "band \(band)")
            #expect(shape.adjustable == adjustable[band], "band \(band)")
            #expect(shape.fixed == fixed[band], "band \(band)")
            #expect(shape.maxArm == maxArm[band], "band \(band)")
            #expect(shape.beads == beads[band], "band \(band)")
            #expect(shape.traps == traps[band], "band \(band)")
            #expect(shape.moves == moves[band], "band \(band)")
            #expect(shape.slack == slack[band], "band \(band)")
            #expect(shape.attempts >= 1 && shape.attempts <= 10_000, "band \(band)")
        }
        var ideas: [PrismIdea?] = []
        for recipe in standard.authored { ideas.append(recipe.idea) }
        let expected: [PrismIdea?] = [.beads, .turnBack, .trap, .fixedChamber, .harmonicDial, .arm, .twoPackets,
                                      .sharedChamber, .wideCrystal, .practice]
        #expect(ideas == expected)
        for index in 0..<standard.authored.count {
            let recipe: PrismRecipe = standard.authored[index]
            let note: String = recipe.note ?? ""
            #expect(!note.isEmpty && note.count <= Manifest.maxNoteLength, "\(note)")
            #expect(recipe.target.phases.count == recipe.chambers.count, "authored \(index)")
            #expect(recipe.target.harmonics.count == recipe.packets.count, "authored \(index)")
            for chamber in 0..<recipe.chambers.count where !recipe.chambers[chamber].adjustable {
                #expect(recipe.target.phases[chamber] == recipe.chambers[chamber].phase,
                        "authored \(index) fixed chamber \(chamber)")
            }
            #expect(recipe.start != recipe.target, "authored \(index)")
        }
    }
}
