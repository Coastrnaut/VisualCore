// BesselFountainCurriculumTests — feature R03-G07-03 T-R03G0703-012 (agent C) (FR-R03G0703-001 … 012;
// SC-R03G0703-001 … 007; clarifications 1 … 5 and the second-pass session; research D4 … D9; plan amendment A3;
// contracts/curriculum.md). The stored catalog (`FountainCurriculum.load()`, decoded once per process) is checked: 100
// entries, 20 per band in band order, ids bf-001 … bf-100; per level the solver finds the stored witness with exactly
// one raising setting within the pump in the whole space and a certificate that
// `BesselFountainReplay.verifyCertificate` re-checks to 1, the witness verifies with `BesselFountainReplay.verify`, its
// actions (`BesselFountainReplay.actions(for:)`: the steps, then a commit) played through `BesselFountainPlay` leave
// it solved at the target with stepCount ≤ budget, and the contrast stops the fountain with the stored reason; 0
// duplicate fingerprints and geometry keys; on the levels of at most 4,096 adjustable settings (every level of the
// band table) a brute force with the public judgement and the board rule finds exactly the target, and
// `PuzzleValidator.certify` with `BesselFountainPuzzle` (uniqueness `.goal`) is valid with shortest == stepCount. The
// 10 authored recipes pass the compiler's acceptance on their own (one raising setting; steps 1, 2, 3, 4, 4, 5, 7, 7,
// 8, 10 as designed), lie within their band's shape (crowns centred on the target with the band's half-widths) and use
// their idea and no later one. Each band of the standard manifest is compiled once per process (a shared static per
// band; `PROBE curriculum-compile-seconds <s> band <b>`, no time assertion) and its entries encode byte for byte equal
// to the stored band; the stored file is the canonical encoding of what it decodes to; with
// `VC_WRITE_CURRICULUM=<path>` the full catalog is compiled and written there instead (the band comparisons are
// skipped). The digest equals a pinned constant ("RECORD" until two host runs agree; the test prints `PROBE
// curriculum-digest <value>`); another seed changes each band's first drawn recipe and no authored level; the first 2
// entries of each band are the authored recipes in order with idea and note, and no entry uses an idea before its
// introduction; generated steps never decrease within a band and band medians rise strictly; palettes and variety
// values equal `LevelVarietyPlanner.planCurriculum` of the compiler's variety specification (research D8); at least 6
// refusals carry "r3-g07.curriculum"; a band with 1 attempt and an unreachable move range fails with `.exhausted`;
// seeds 0 and UInt64.max are accepted. Explicit types, plain loops, typed throws through `Result`.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import BesselFountainCore

@Suite struct BesselFountainCurriculumTests {
    typealias Curriculum = FountainCurriculum
    typealias Manifest = FountainCurriculumManifest
    typealias Compiler = BesselFountainCompiler
    typealias Level = BesselFountainLevel
    typealias Entry = FountainCurriculumEntry
    typealias Puzzle = BesselFountainPuzzle
    typealias Replay = BesselFountainReplay
    typealias Basin = BesselFountainBasin
    typealias Play = BesselFountainPlay

    /// The pinned catalog digest ("RECORD" until the writing run and two host runs agree, T-R03G0703-015).
    static let pinnedDigest: String = "0fad941534227e9b86996385b464ca28843120f8a57cd9da363c6081f244fbcf"
    /// The variety palettes of research D8, in planner order.
    static let paletteOrder: [String] = ["spring", "lagoon", "ember", "moonwell", "aurora"]
    /// The variety ranges of research D8.
    static let varietyRanges: [String: ClosedRange<Double>] = [
        "glow": 0.6...1.0, "swell": 0.85...1.15, "rippleSpeed": 0.8...1.2,
    ]
    /// The catalog index at which each idea is introduced (spec "Ideas", contract "Idea use").
    static let introductions: [FountainIdea: Int] = [
        .oneCrown: 0, .lower: 1, .twoSlots: 20, .lid: 21, .modeDial: 40, .fixedSlot: 41, .pumpBinds: 60,
        .trough: 61, .wideBasin: 80,
    ]
    /// The idea each band teaches last (the one a `practice` level repeats); band 5's practice repeats `wideBasin`.
    static let bandIdeas: [FountainIdea] = [.lower, .lid, .fixedSlot, .trough, .wideBasin]
    /// The steps of the authored recipes, as designed (research D7).
    static let authoredSteps: [Int] = [1, 2, 3, 4, 4, 5, 7, 7, 8, 10]
    /// The changed adjustable slots of the authored witnesses, as designed.
    static let authoredChanged: [Int] = [1, 1, 2, 2, 2, 2, 3, 2, 3, 3]
    /// The crown counts of the authored recipes, as designed (authored 0 teaches exactly one crown).
    static let authoredCrowns: [Int] = [1, 1, 2, 2, 2, 3, 3, 3, 4, 4]
    /// The lid counts of the authored recipes, as designed.
    static let authoredLids: [Int] = [0, 0, 0, 1, 1, 1, 1, 1, 2, 2]
    /// The largest adjustable-setting count checked by the brute force (the judgement digest's limit).
    static let bruteForceCap: Int = 4_096
    /// The largest level budget: 60.
    static let budgetCap: Int = 60
    /// The unit of crown half-widths in the band shapes: 32 height steps.
    static let halfWidthUnit: Int = 32
    /// The output path of the test-only write switch, or nil.
    static let writePath: String? = {
        guard let path = ProcessInfo.processInfo.environment["VC_WRITE_CURRICULUM"], !path.isEmpty else { return nil }
        return path
    }()

    // MARK: Shared work

    /// The stored catalog, decoded once per process.
    static let loaded: Result<Curriculum, FountainCurriculumError> = Result { () throws(FountainCurriculumError) in
        try Curriculum.load()
    }

    /// A band's fresh entries and rejection counts.
    typealias BandPart = (entries: [Entry], rejections: [String: Int])

    /// Band 0 of the standard manifest, compiled once per process.
    static let band0: Result<BandPart, FountainCurriculumError> = timedBand(0)
    /// Band 1 of the standard manifest, compiled once per process.
    static let band1: Result<BandPart, FountainCurriculumError> = timedBand(1)
    /// Band 2 of the standard manifest, compiled once per process.
    static let band2: Result<BandPart, FountainCurriculumError> = timedBand(2)
    /// Band 3 of the standard manifest, compiled once per process.
    static let band3: Result<BandPart, FountainCurriculumError> = timedBand(3)
    /// Band 4 of the standard manifest, compiled once per process.
    static let band4: Result<BandPart, FountainCurriculumError> = timedBand(4)

    /// The shared compilation of `band` (entries and rejection counts).
    static func freshPart(_ band: Int) -> Result<BandPart, FountainCurriculumError> {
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
    static func timedBand(_ band: Int) -> Result<BandPart, FountainCurriculumError> {
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let result: Result<BandPart, FountainCurriculumError> = Result { () throws(FountainCurriculumError) in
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
        let result: Result<Manifest, FountainCurriculumError> = Result { () throws(FountainCurriculumError) in
            try Manifest(id: standard.id, seed: seed, shapes: standard.shapes, authored: standard.authored)
        }
        switch result {
        case .success(let manifest): return manifest
        case .failure: return nil
        }
    }

    // MARK: Helpers

    /// The id of catalog index `index`: "bf-" and index + 1 in three digits.
    static func levelID(_ index: Int) -> String {
        CurriculumText.levelID(prefix: "bf", index: index)
    }

    /// The witness stored in `entry`, as `BesselFountainReplay.verify` and the compiler's `ideas` take it.
    static func witness(_ entry: Entry) -> FountainWitness {
        FountainWitness(target: entry.target, steps: entry.steps, changedSlots: entry.changedSlots,
                        raisingSettings: entry.raisingSettings, work: 0, contrast: entry.contrast, certificate: nil)
    }

    /// The number of settings of the adjustable slots of `level` (the product of their domain sizes).
    static func settingCount(_ level: Level) -> Int {
        var product: Int = 1
        for slot in level.adjustableSlots { product *= Basin.domain(level, slot: slot).count }
        return product
    }

    /// The largest step count between two boards of `level`: Σ over the adjustable slots of ⌊|modes| / 2⌋ + 2L.
    static func largestDistance(_ level: Level) -> Int {
        var total: Int = 0
        for slot in level.adjustableSlots { total += level.slots[slot].modes.count / 2 + 2 * level.limit }
        return total
    }

    /// Every setting the public judgement raises within the pump (a board of the level), over all adjustable-slot
    /// domain values in odometer order (last adjustable slot fastest), fixed slots at their terms. Cost: one board
    /// check and at most one judgement per setting; call only below ``bruteForceCap``.
    static func bruteForce(_ level: Level) -> [FountainSetting] {
        let slots: [Int] = level.adjustableSlots
        var domains: [[DrumTerm]] = []
        for slot in slots { domains.append(Basin.domain(level, slot: slot)) }
        let puzzle: Puzzle = Puzzle(level: level)
        var values: [Int] = [Int](repeating: 0, count: slots.count)
        var found: [FountainSetting] = []
        for _ in 0..<settingCount(level) {
            var terms: [DrumTerm] = level.startSetting.slots
            for position in 0..<slots.count { terms[slots[position]] = domains[position][values[position]] }
            let setting: FountainSetting = FountainSetting(slots: terms)
            if puzzle.isBoard(setting) && Basin.judge(level, setting: setting).rises { found.append(setting) }
            var position: Int = slots.count - 1
            while position >= 0 {
                values[position] += 1
                if values[position] < domains[position].count { break }
                values[position] = 0
                position -= 1
            }
        }
        return found
    }

    /// The number of slots of `recipe` of `kind`.
    static func count(_ recipe: FountainRecipe, kind: SlotKind) -> Int {
        var total: Int = 0
        for slotKind in recipe.kinds where slotKind == kind { total += 1 }
        return total
    }

    /// Σ L over the adjustable slots of `recipe` plus Σ |level| of its fixed slots (the pump that never binds).
    static func freePump(_ recipe: FountainRecipe) -> Int {
        var total: Int = 0
        for slot in 0..<recipe.kinds.count {
            total += recipe.kinds[slot] == .fixed ? abs(recipe.start[slot].level) : recipe.limit
        }
        return total
    }

    /// The refusal `body` throws, or nil when it succeeds.
    static func refusal(_ body: () throws(FountainCurriculumError) -> Void) -> FountainCurriculumError? {
        let result: Result<Void, FountainCurriculumError> = Result { () throws(FountainCurriculumError) in
            try body()
        }
        switch result {
        case .success: return nil
        case .failure(let error): return error
        }
    }

    /// The manifest of the standard id and seed with `shapes` and `authored`, or its refusal.
    static func refusal(shapes: [FountainBandShape], authored: [FountainRecipe],
                        id: String = "bessel-fountain") -> FountainCurriculumError? {
        refusal { () throws(FountainCurriculumError) in
            _ = try Manifest(id: id, seed: 1, shapes: shapes, authored: authored)
        }
    }

    /// `shape` with other values (nil keeps the shape's own).
    static func reshaped(_ shape: FountainBandShape, name: String? = nil, rings: [Int]? = nil,
                         slots: ClosedRange<Int>? = nil, modes: ClosedRange<Int>? = nil,
                         limit: ClosedRange<Int>? = nil, crowns: ClosedRange<Int>? = nil,
                         halfWidth: ClosedRange<Int>? = nil, lids: ClosedRange<Int>? = nil,
                         moves: ClosedRange<Int>? = nil, slack: Int? = nil, attempts: Int? = nil) -> FountainBandShape {
        FountainBandShape(name: name ?? shape.name, rings: rings ?? shape.rings, slots: slots ?? shape.slots,
                          adjustable: shape.adjustable, full: shape.full, modes: modes ?? shape.modes,
                          fixed: shape.fixed, limit: limit ?? shape.limit, binds: shape.binds,
                          crowns: crowns ?? shape.crowns, halfWidth: halfWidth ?? shape.halfWidth,
                          lids: lids ?? shape.lids, moves: moves ?? shape.moves, slack: slack ?? shape.slack,
                          attempts: attempts ?? shape.attempts)
    }

    /// `recipe` with other parts (nil keeps the recipe's own).
    static func rebuilt(_ recipe: FountainRecipe, target: [DrumTerm]? = nil, start: [DrumTerm]? = nil,
                        crowns: [FountainCrown]? = nil, slack: Int? = nil, idea: FountainIdea?? = nil,
                        note: String?? = nil) -> FountainRecipe {
        FountainRecipe(rings: recipe.rings, limit: recipe.limit, pump: recipe.pump, kinds: recipe.kinds,
                       modes: recipe.modes, target: target ?? recipe.target, start: start ?? recipe.start,
                       crowns: crowns ?? recipe.crowns, lids: recipe.lids, slack: slack ?? recipe.slack,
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
    static func firstDrawn(_ shape: FountainBandShape, band: Int, seed: UInt64, index: Int) -> FountainRecipe? {
        let levelSeed: UInt64 = SeedDerivation.derive(seed, index: UInt64(index))
        for attempt in 0..<max(0, shape.attempts) {
            var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(levelSeed, index: UInt64(attempt)))
            if let recipe = Compiler.generate(shape, band: band, random: &random) { return recipe }
        }
        return nil
    }

    /// The idea an authored recipe must use: its own, or its band's idea for `practice`.
    static func taughtIdea(_ recipe: FountainRecipe, band: Int) -> FountainIdea? {
        recipe.idea == .practice ? bandIdeas[band] : recipe.idea
    }

    /// Whether any step of `steps` turns a level dial by −1.
    static func lowers(_ steps: [FountainMove]) -> Bool {
        for move in steps where move.dial == .level && move.direction == -1 { return true }
        return false
    }

    // MARK: Authored recipes (research D7)

    @Test(arguments: 0..<10) func authoredRecipePassesTheChecks(index: Int) throws {
        let recipe: FountainRecipe = Manifest.standard.authored[index]
        let band: Int = index / Manifest.authoredPerBand
        let catalogIndex: Int = band * Manifest.perBand + index % Manifest.authoredPerBand
        let level: Level = try Compiler.level(from: recipe, id: Self.levelID(catalogIndex), budget: Self.budgetCap)
        let target: FountainSetting = FountainSetting(slots: recipe.target)
        let accepted: Result<FountainWitness, CurriculumRejection> = Compiler.accept(
            level, target: target, moves: 1...Self.budgetCap, slack: recipe.slack)
        guard case .success(let witness) = accepted else {
            Issue.record("authored \(index) refused: \(accepted)")
            return
        }
        #expect(witness.raisingSettings == 1, "authored \(index)")
        #expect(witness.target == target, "authored \(index)")
        #expect(witness.stepCount == Self.authoredSteps[index], "authored \(index) steps \(witness.steps)")
        #expect(witness.changedSlots == Self.authoredChanged[index], "authored \(index)")
        #expect(recipe.crowns.count == Self.authoredCrowns[index], "authored \(index)")
        #expect(recipe.lids.count == Self.authoredLids[index], "authored \(index)")
        #expect(witness.stepCount + recipe.slack <= Self.budgetCap, "authored \(index)")
        #expect(witness.contrast != nil, "authored \(index)")
        let certificate: ProductRefutation = try #require(witness.certificate, "authored \(index)")
        #expect(try Replay.verifyCertificate(level, certificate) == 1, "authored \(index)")
        #expect(Self.settingCount(level) <= Self.bruteForceCap, "authored \(index)")
        let solutions: [FountainSetting] = Self.bruteForce(level)
        let expected: [FountainSetting] = [target]
        #expect(solutions == expected, "authored \(index)")

        let used: Set<FountainIdea> = Compiler.ideas(level, witness: witness)
        let taught: FountainIdea = try #require(Self.taughtIdea(recipe, band: band))
        #expect(used.contains(taught), "authored \(index) does not use \(taught): \(used)")
        for idea in used where idea != .practice {
            let introduced: Int = Self.introductions[idea] ?? Int.max
            #expect(introduced <= catalogIndex, "authored \(index) uses \(idea) before \(introduced)")
        }
        // The first basin only raises; the second needs a level step below its start.
        if index == 0 { #expect(!Self.lowers(witness.steps), "authored 0 lowers: \(witness.steps)") }
        if index == 1 { #expect(Self.lowers(witness.steps), "authored 1 does not lower") }

        // Each authored recipe lies within its band's shape.
        let shape: FountainBandShape = Manifest.standard.shapes[band]
        #expect(shape.rings.contains(recipe.rings), "authored \(index)")
        #expect(shape.slots.contains(recipe.kinds.count), "authored \(index)")
        let fixed: Int = Self.count(recipe, kind: .fixed)
        let full: Int = Self.count(recipe, kind: .full)
        #expect(shape.adjustable.contains(recipe.kinds.count - fixed), "authored \(index)")
        #expect(shape.full.contains(full), "authored \(index)")
        #expect(shape.fixed.contains(fixed), "authored \(index)")
        for slot in 0..<recipe.kinds.count where recipe.kinds[slot] == .full {
            #expect(shape.modes.contains(recipe.modes[slot].count), "authored \(index) slot \(slot)")
        }
        #expect(shape.limit.contains(recipe.limit), "authored \(index)")
        #expect((recipe.pump < Self.freePump(recipe)) == shape.binds, "authored \(index) pump \(recipe.pump)")
        #expect(shape.crowns.contains(recipe.crowns.count), "authored \(index)")
        #expect(shape.lids.contains(recipe.lids.count), "authored \(index)")
        #expect(shape.moves.contains(witness.stepCount), "authored \(index)")
        #expect(recipe.slack == shape.slack, "authored \(index)")
        let heights: [Int] = Basin.heights(level, setting: target)
        for crown in recipe.crowns {
            let width: Int = crown.high - crown.low
            #expect(crown.ring < recipe.rings, "authored \(index) crown on the rim")
            #expect(crown.low + crown.high == 2 * heights[crown.ring], "authored \(index) crown \(crown.ring)")
            #expect(width % (2 * Self.halfWidthUnit) == 0, "authored \(index) crown \(crown.ring)")
            #expect(shape.halfWidth.contains(width / (2 * Self.halfWidthUnit)), "authored \(index) crown \(crown.ring)")
        }
        for lid in recipe.lids { #expect(lid.last < recipe.rings, "authored \(index) lid on the rim") }
    }

    // MARK: Catalog (SC-001, SC-003)

    @Test func catalogShapeAndIDs() throws {
        let catalog: Curriculum = try Self.catalog()
        #expect(catalog.id == "bessel-fountain")
        #expect(catalog.id == Manifest.standard.id)
        #expect(catalog.seed == Manifest.standard.seed)
        #expect(catalog.entries.count == Manifest.bandCount * Manifest.perBand)
        for i in 0..<catalog.entries.count {
            let entry: Entry = catalog.entries[i]
            #expect(entry.index == i)
            #expect(entry.band == i / Manifest.perBand)
            #expect(entry.level.id == Self.levelID(i))
            #expect(entry.stepCount == entry.steps.count, "\(entry.level.id)")
            #expect(entry.stepCount >= 1, "\(entry.level.id)")
            #expect(entry.stepCount <= entry.level.budget, "\(entry.level.id)")
            #expect(entry.raisingSettings == 1, "\(entry.level.id)")
            #expect(!entry.level.certifiedImpossible, "\(entry.level.id)")
        }
        #expect(Self.levelID(0) == "bf-001")
        #expect(Self.levelID(99) == "bf-100")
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

        let result: FountainSolverResult = try BesselFountainSolver.solve(level, budget: Compiler.workBudget)
        guard case .solved(let solved) = result else {
            Issue.record("\(id) does not solve: \(result)")
            return
        }
        #expect(solved.raisingSettings == 1, "\(id)")
        #expect(solved.target == entry.target, "\(id)")
        #expect(solved.steps == entry.steps, "\(id)")
        #expect(solved.changedSlots == entry.changedSlots, "\(id)")
        #expect(solved.contrast == entry.contrast, "\(id)")
        let certificate: ProductRefutation = try #require(solved.certificate, "\(id) has no certificate")
        #expect(try Replay.verifyCertificate(level, certificate) == 1, "\(id)")

        #expect(Replay.verify(level, witness: Self.witness(entry)), "\(id)")
        #expect(entry.stepCount <= level.budget, "\(id)")
        let slack: Int = entry.idea == nil
            ? Manifest.standard.shapes[entry.band].slack
            : Manifest.standard.authored[entry.band * Manifest.authoredPerBand + index % Manifest.perBand].slack
        #expect(level.budget == min(Self.budgetCap, entry.stepCount + slack), "\(id)")

        // The witness actions (steps, then a commit) played through the public play.
        var play: Play = Play(level: level)
        let actions: [BesselFountainAction] = Replay.actions(for: Self.witness(entry))
        #expect(actions.count == entry.stepCount + 1, "\(id)")
        for action in actions {
            if case .failure(let rejection) = play.apply(action) {
                Issue.record("\(id) refuses \(action): \(rejection)")
            }
        }
        #expect(play.state.status == .solved, "\(id)")
        #expect(play.state.setting == entry.target, "\(id)")
        #expect(play.state.movesSpent == entry.stepCount, "\(id)")

        let contrast: FountainContrast = try #require(entry.contrast, "\(id) has no contrast")
        let puzzle: Puzzle = Puzzle(level: level)
        let moved: FountainSetting = try #require(puzzle.apply(contrast.move, to: entry.target), "\(id)")
        let judgement: FountainJudgement = Basin.judge(level, setting: moved)
        #expect(!judgement.rises, "\(id)")
        #expect(judgement.reason == contrast.reason, "\(id)")
    }

    /// Spec SC-002: the brute force and `PuzzleValidator.certify` on every level of at most 4,096 settings.
    @Test(arguments: 0..<100) func bruteForceAndCertify(index: Int) throws {
        let catalog: Curriculum = try Self.catalog()
        try #require(index < catalog.entries.count)
        let entry: Entry = catalog.entries[index]
        let level: Level = entry.level
        guard Self.settingCount(level) <= Self.bruteForceCap else { return }

        let solutions: [FountainSetting] = Self.bruteForce(level)
        let expected: [FountainSetting] = [entry.target]
        #expect(solutions == expected, "\(level.id): raising settings \(solutions)")

        // Every board lies within the largest distance of the start, so this depth covers every board.
        let puzzle: Puzzle = Puzzle(level: level)
        let depth: Int = max(1, Self.largestDistance(level))
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: depth, maxBranching: 16,
                                                        nodeBudget: 1_000_000)
        let puzzleLevel: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(
            rulesID: puzzle.rulesID, start: puzzle.start, solution: entry.steps, uniqueness: .goal, budget: budget)
        let certificate: PuzzleCertificate = PuzzleValidator.certify(puzzleLevel, rules: puzzle)
        #expect(certificate.verdict == .valid, "\(level.id)")
        #expect(certificate.shortest == entry.stepCount, "\(level.id)")
        #expect(certificate.solvedStates == 1, "\(level.id)")
    }

    /// Every band's largest space (1,372 settings, spec "Band shapes") is below the cap, so all 100 levels reach the
    /// brute force.
    @Test func bruteForceCoversEveryLevel() throws {
        let catalog: Curriculum = try Self.catalog()
        var covered: Int = 0
        var largest: Int = 0
        for entry in catalog.entries {
            let count: Int = Self.settingCount(entry.level)
            largest = max(largest, count)
            if count <= Self.bruteForceCap { covered += 1 }
        }
        print("PROBE curriculum-brute-force-levels \(covered) largest \(largest)")
        #expect(covered == catalog.entries.count)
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
            var terms: [String] = []
            for term in entry.target.slots { terms.append("\(term.mode).\(term.level)") }
            text += "\(entry.level.fingerprint) \(entry.stepCount) " + terms.joined(separator: ",") + "\n"
        }
        #expect(catalog.digest == StableHash.sha256Hex(Array(text.utf8)))
        let sampleTerms: [DrumTerm] = [DrumTerm(mode: 2, level: -1), DrumTerm(mode: 4, level: 2)]
        let sample: FountainSetting = FountainSetting(slots: sampleTerms)
        #expect(Curriculum.termsText(sample) == "2.-1,4.2")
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
            let shape: FountainBandShape = standard.shapes[band]
            let first: FountainRecipe? = Self.firstDrawn(shape, band: band, seed: standard.seed, index: index)
            let second: FountainRecipe? = Self.firstDrawn(shape, band: band, seed: other.seed, index: index)
            #expect(first != nil && second != nil, "band \(band)")
            #expect(first != second, "band \(band): another seed draws the same first recipe")
            for position in 0..<Manifest.authoredPerBand {
                let entry: Entry = catalog.entries[band * Manifest.perBand + position]
                let recipe: FountainRecipe = other.authored[band * Manifest.authoredPerBand + position]
                let rebuilt: Level = try Compiler.level(from: recipe, id: entry.level.id, budget: entry.level.budget)
                #expect(rebuilt == entry.level, "\(entry.level.id)")
            }
        }
    }

    // MARK: Teaching (SC-005)

    @Test func authoredLevelsOpenEachBand() throws {
        let catalog: Curriculum = try Self.catalog()
        let authored: [FountainRecipe] = Manifest.standard.authored
        for band in 0..<Manifest.bandCount {
            for position in 0..<Manifest.perBand {
                let entry: Entry = catalog.entries[band * Manifest.perBand + position]
                guard position < Manifest.authoredPerBand else {
                    #expect(entry.idea == nil && entry.note == nil, "\(entry.level.id)")
                    continue
                }
                let recipe: FountainRecipe = authored[band * Manifest.authoredPerBand + position]
                #expect(entry.idea != nil && entry.idea == recipe.idea, "\(entry.level.id)")
                #expect(entry.note != nil && entry.note == recipe.note, "\(entry.level.id)")
                let note: String = entry.note ?? ""
                #expect(!note.isEmpty && note.count <= Manifest.maxNoteLength, "\(entry.level.id)")
                let rebuilt: Level = try Compiler.level(from: recipe, id: entry.level.id, budget: entry.level.budget)
                #expect(rebuilt == entry.level, "\(entry.level.id)")
                #expect(entry.target.slots == recipe.target, "\(entry.level.id)")
                #expect(entry.level.startSetting.slots == recipe.start, "\(entry.level.id)")
                #expect(entry.level.budget == min(Self.budgetCap, entry.stepCount + recipe.slack),
                        "\(entry.level.id)")
                #expect(entry.level.startSetting != entry.target, "\(entry.level.id)")
            }
        }
    }

    @Test func noIdeaBeforeItsIntroduction() throws {
        let catalog: Curriculum = try Self.catalog()
        for (idea, index) in Self.introductions {
            #expect(catalog.entries[index].idea == idea, "\(idea) is introduced at \(index)")
        }
        for entry in catalog.entries {
            let used: Set<FountainIdea> = Compiler.ideas(entry.level, witness: Self.witness(entry))
            #expect(used.contains(.oneCrown), "\(entry.level.id)")
            for idea in used where idea != .practice {
                let introduced: Int = Self.introductions[idea] ?? Int.max
                #expect(introduced <= entry.index, "\(entry.level.id) uses \(idea) before \(introduced)")
            }
            if let idea = entry.idea {
                let taught: FountainIdea = idea == .practice ? Self.bandIdeas[entry.band] : idea
                #expect(used.contains(taught), "\(entry.level.id) does not use \(taught)")
            }
        }
    }

    // MARK: Progression (SC-006)

    @Test func stepsRiseWithinAndAcrossBands() throws {
        let catalog: Curriculum = try Self.catalog()
        var medians: [Double] = []
        for band in 0..<Manifest.bandCount {
            var steps: [Int] = []
            for position in Manifest.authoredPerBand..<Manifest.perBand {
                steps.append(catalog.entries[band * Manifest.perBand + position].stepCount)
            }
            for i in 1..<steps.count {
                #expect(steps[i - 1] <= steps[i], "band \(band) steps \(steps)")
            }
            let shape: FountainBandShape = Manifest.standard.shapes[band]
            for value in steps { #expect(shape.moves.contains(value), "band \(band) steps \(value)") }
            medians.append(Self.median(steps))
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
        let shapes: [FountainBandShape] = standard.shapes
        let authored: [FountainRecipe] = standard.authored
        var shapes4: [FountainBandShape] = shapes
        shapes4.removeLast()
        var authored9: [FountainRecipe] = authored
        authored9.removeLast()
        var noName: [FountainBandShape] = shapes
        noName[0] = Self.reshaped(noName[0], name: "")
        var oddRings: [FountainBandShape] = shapes
        oddRings[0] = Self.reshaped(oddRings[0], rings: [8, 10])
        var noAttempts: [FountainBandShape] = shapes
        noAttempts[0] = Self.reshaped(noAttempts[0], attempts: 0)
        // Band 1 (one adjustable slot, no fixed slot) cannot fill 2 slots.
        var twoSlots: [FountainBandShape] = shapes
        twoSlots[0] = Self.reshaped(twoSlots[0], slots: 2...2)
        var longMoves: [FountainBandShape] = shapes
        longMoves[1] = Self.reshaped(longMoves[1], moves: 3...33)
        // Band 3 has a full slot, so its mode counts must lie within 2 … 5.
        var oneMode: [FountainBandShape] = shapes
        oneMode[2] = Self.reshaped(oneMode[2], modes: 1...3)
        var bigLimit: [FountainBandShape] = shapes
        bigLimit[3] = Self.reshaped(bigLimit[3], limit: 2...4)
        var noCrowns: [FountainBandShape] = shapes
        noCrowns[3] = Self.reshaped(noCrowns[3], crowns: 0...5)
        var zeroWidth: [FountainBandShape] = shapes
        zeroWidth[4] = Self.reshaped(zeroWidth[4], halfWidth: 0...6)
        var manyLids: [FountainBandShape] = shapes
        manyLids[4] = Self.reshaped(manyLids[4], lids: 2...9)
        var bigShapeSlack: [FountainBandShape] = shapes
        bigShapeSlack[4] = Self.reshaped(bigShapeSlack[4], slack: 11)

        var longNote: [FountainRecipe] = authored
        let tooLong: String? = String(repeating: "n", count: 81)
        longNote[0] = Self.rebuilt(longNote[0], note: tooLong)
        var emptyNote: [FountainRecipe] = authored
        let empty: String? = ""
        emptyNote[1] = Self.rebuilt(emptyNote[1], note: empty)
        var startRises: [FountainRecipe] = authored
        startRises[2] = Self.rebuilt(startRises[2], start: startRises[2].target)
        var sunkTarget: [FountainRecipe] = authored
        // Authored 0 at level −1: ring 3 at −826, outside the crown 570 … 1,082.
        sunkTarget[0] = Self.rebuilt(sunkTarget[0], target: [DrumTerm(mode: 1, level: -1)])
        var offBoard: [FountainRecipe] = authored
        // Authored 0 has L 1, so level 2 is not a board.
        offBoard[0] = Self.rebuilt(offBoard[0], target: [DrumTerm(mode: 1, level: 2)])
        var badCrown: [FountainRecipe] = authored
        var strayCrowns: [FountainCrown] = authored[1].crowns
        strayCrowns.append(FountainCrown(ring: 9, low: -100, high: 100))
        badCrown[1] = Self.rebuilt(badCrown[1], crowns: strayCrowns)
        var bigSlack: [FountainRecipe] = authored
        bigSlack[3] = Self.rebuilt(bigSlack[3], slack: 11)
        var noIdea: [FountainRecipe] = authored
        let missing: FountainIdea? = nil
        noIdea[4] = Self.rebuilt(noIdea[4], idea: .some(missing))

        var cases: [(FountainCurriculumError?, FountainCurriculumError)] = []
        cases.append((Self.refusal(shapes: shapes, authored: authored, id: "Bessel_Fountain"), .manifest("id")))
        cases.append((Self.refusal(shapes: shapes4, authored: authored), .manifest("shapes")))
        cases.append((Self.refusal(shapes: shapes, authored: authored9), .manifest("authored")))
        cases.append((Self.refusal(shapes: noName, authored: authored), .shape(band: 0, reason: "name")))
        cases.append((Self.refusal(shapes: oddRings, authored: authored), .shape(band: 0, reason: "rings")))
        cases.append((Self.refusal(shapes: noAttempts, authored: authored), .shape(band: 0, reason: "attempts")))
        cases.append((Self.refusal(shapes: twoSlots, authored: authored), .shape(band: 0, reason: "fixed")))
        cases.append((Self.refusal(shapes: longMoves, authored: authored), .shape(band: 1, reason: "moves")))
        cases.append((Self.refusal(shapes: oneMode, authored: authored), .shape(band: 2, reason: "modes")))
        cases.append((Self.refusal(shapes: bigLimit, authored: authored), .shape(band: 3, reason: "limit")))
        cases.append((Self.refusal(shapes: noCrowns, authored: authored), .shape(band: 3, reason: "crowns")))
        cases.append((Self.refusal(shapes: zeroWidth, authored: authored), .shape(band: 4, reason: "halfWidth")))
        cases.append((Self.refusal(shapes: manyLids, authored: authored), .shape(band: 4, reason: "lids")))
        cases.append((Self.refusal(shapes: bigShapeSlack, authored: authored), .shape(band: 4, reason: "slack")))
        cases.append((Self.refusal(shapes: shapes, authored: longNote), .recipe(index: 0, reason: "note")))
        cases.append((Self.refusal(shapes: shapes, authored: emptyNote), .recipe(index: 1, reason: "note")))
        cases.append((Self.refusal(shapes: shapes, authored: startRises),
                      .recipe(index: 2, reason: "r3-g07.start")))
        cases.append((Self.refusal(shapes: shapes, authored: sunkTarget), .recipe(index: 0, reason: "target")))
        cases.append((Self.refusal(shapes: shapes, authored: offBoard), .recipe(index: 0, reason: "target")))
        cases.append((Self.refusal(shapes: shapes, authored: badCrown), .recipe(index: 1, reason: "r3-g07.crown")))
        cases.append((Self.refusal(shapes: shapes, authored: bigSlack), .recipe(index: 3, reason: "slack")))
        cases.append((Self.refusal(shapes: shapes, authored: noIdea), .recipe(index: 4, reason: "idea")))

        #expect(cases.count >= 6)
        for (found, expected) in cases {
            #expect(found == expected)
            #expect(found?.reasonCode == "r3-g07.curriculum")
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
        let inputs: [(Data, FountainCurriculumError)] = [
            (schemaTwo, .schema(2)), (tampered, .digest), (shortSeed, .resource), (upperSeed, .resource),
            (malformed, .resource), (placeholder, .resource),
        ]
        for (data, expected) in inputs {
            let found: FountainCurriculumError? = Self.refusal { () throws(FountainCurriculumError) in
                _ = try Curriculum.decode(data)
            }
            #expect(found == expected)
            #expect(found?.reasonCode == "r3-g07.curriculum")
        }
        let accepted: FountainCurriculumError? = Self.refusal { () throws(FountainCurriculumError) in
            _ = try Curriculum.decode(empty.encoded())
        }
        #expect(accepted == nil)
    }

    /// A stored entry whose step row, target row, contrast text or idea is malformed is refused as `resource`.
    @Test func malformedStoredEntriesAreRefused() throws {
        let catalog: Curriculum = try Self.catalog()
        let entry: Entry = try #require(catalog.entries.first)
        let single: Curriculum = Curriculum(id: catalog.id, seed: catalog.seed, entries: [entry], rejections: [:])
        let text: String = String(decoding: single.encoded(), as: UTF8.self)
        var bad: [String] = []

        let move: FountainMove = try #require(entry.steps.first)
        let row: String = "\"steps\":[[\(move.slot),\"\(move.dial.rawValue)\",\(move.direction)]"
        #expect(text.contains(row))
        bad.append(text.replacingOccurrences(of: row, with: "\"steps\":[[\(move.slot),\"dial\",\(move.direction)]"))
        bad.append(text.replacingOccurrences(of: row,
                                             with: "\"steps\":[[\(move.slot),\"\(move.dial.rawValue)\",2]"))
        bad.append(text.replacingOccurrences(of: row, with: "\"steps\":[[\(move.slot),\"\(move.dial.rawValue)\"]"))

        let term: DrumTerm = try #require(entry.target.slots.first)
        let targetRow: String = "\"target\":[[\(term.mode),\(term.level)]"
        #expect(text.contains(targetRow))
        bad.append(text.replacingOccurrences(of: targetRow, with: "\"target\":[[\(term.mode),\(term.level),0]"))

        let idea: String = "\"idea\":\"" + (entry.idea?.rawValue ?? "") + "\""
        #expect(text.contains(idea))
        bad.append(text.replacingOccurrences(of: idea, with: "\"idea\":\"twoCrowns\""))

        if let contrast = entry.contrast {
            let reason: String = "\"reason\":\"" + Curriculum.reasonText(contrast.reason) + "\""
            #expect(text.contains(reason))
            bad.append(text.replacingOccurrences(of: reason, with: "\"reason\":\"crown.03\""))
        }
        for corrupted in bad {
            #expect(corrupted != text)
            // The entry checks run before the digest check, so each corruption is refused as `resource`.
            let found: FountainCurriculumError? = Self.refusal { () throws(FountainCurriculumError) in
                _ = try Curriculum.decode(Data(corrupted.utf8))
            }
            #expect(found == .resource, "\(String(describing: found))")
        }
        let intact: FountainCurriculumError? = Self.refusal { () throws(FountainCurriculumError) in
            _ = try Curriculum.decode(Data(text.utf8))
        }
        #expect(intact == nil)
    }

    @Test func storedRowsRoundTrip() {
        var reasons: [FountainReason] = []
        reasons.append(.crownUnmet(ring: 3))
        reasons.append(.lidContact(lid: 1, ring: 11))
        for reason in reasons {
            let text: String = Curriculum.reasonText(reason)
            #expect(Curriculum.reason(text: text) == reason, "\(text)")
        }
        #expect(Curriculum.reasonText(.crownUnmet(ring: 0)) == "crown.0")
        #expect(Curriculum.reasonText(.lidContact(lid: 0, ring: 4)) == "lid.0.4")
        let bad: [String] = ["", "-", "crown", "crown.", "crown.01", "crown.1.2", "lid.1", "lid.a.1", "lid.1.2.3",
                             "Crown.1", "pin.1.2", "lid.-1.2", "crown.+1"]
        for text in bad { #expect(Curriculum.reason(text: text) == nil, "\(text)") }
        let moves: [FountainMove] = [FountainMove(slot: 1, dial: .mode, direction: 1),
                                     FountainMove(slot: 3, dial: .level, direction: -1)]
        for move in moves {
            #expect(Curriculum.move(slot: move.slot, dial: move.dial.rawValue, direction: move.direction) == move,
                    "\(move)")
        }
        #expect(Curriculum.move(slot: -1, dial: "level", direction: 1) == nil)
        #expect(Curriculum.move(slot: 0, dial: "Level", direction: 1) == nil)
        #expect(Curriculum.move(slot: 0, dial: "mode", direction: 0) == nil)
        #expect(Curriculum.move(slot: 0, dial: "mode", direction: 2) == nil)
        #expect(Curriculum.move(slot: 0, dial: "level", direction: -2) == nil)
    }

    /// An authored recipe that passes the manifest but not the compiler's checks refuses the whole band: authored 2
    /// without its ring 5 crown leaves 2 raising settings.
    @Test func failingAuthoredRecipeRefusesTheBand() throws {
        let standard: Manifest = Manifest.standard
        var authored: [FountainRecipe] = standard.authored
        var kept: [FountainCrown] = []
        for crown in authored[2].crowns where crown.ring != 5 { kept.append(crown) }
        #expect(kept.count == authored[2].crowns.count - 1)
        authored[2] = Self.rebuilt(authored[2], crowns: kept)
        let manifest: Manifest = try Manifest(id: standard.id, seed: standard.seed, shapes: standard.shapes,
                                              authored: authored)
        let found: FountainCurriculumError? = Self.refusal { () throws(FountainCurriculumError) in
            _ = try Compiler.compileBand(manifest, band: 1)
        }
        #expect(found == .recipe(index: 2, reason: "ambiguous"))
        #expect(found?.reasonCode == "r3-g07.curriculum")
    }

    @Test func oneAttemptBandIsExhausted() throws {
        let standard: Manifest = Manifest.standard
        var shapes: [FountainBandShape] = standard.shapes
        // One amplitude slot of L ≤ 2 is at most 4 steps from any target, so 25 … 30 cannot be accepted.
        shapes[0] = Self.reshaped(shapes[0], moves: 25...30, attempts: 1)
        let manifest: Manifest = try Manifest(id: standard.id, seed: standard.seed, shapes: shapes,
                                              authored: standard.authored)
        let found: FountainCurriculumError? = Self.refusal { () throws(FountainCurriculumError) in
            _ = try Compiler.compileBand(manifest, band: 0)
        }
        #expect(found?.reasonCode == "r3-g07.curriculum")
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
        let found: FountainCurriculumError? = Self.refusal { () throws(FountainCurriculumError) in
            _ = try Compiler.compileBand(Manifest.standard, band: Manifest.bandCount)
        }
        #expect(found == .shape(band: Manifest.bandCount, reason: "band"))
        #expect(found?.reasonCode == "r3-g07.curriculum")
    }

    /// A geometry key repeated across bands refuses the whole compilation with the later level.
    @Test func crossBandDuplicateRefusesTheCatalog() throws {
        let standard: Manifest = Manifest.standard
        let shapes: [FountainBandShape] = [FountainBandShape](repeating: standard.shapes[0],
                                                              count: standard.shapes.count)
        var authored: [FountainRecipe] = standard.authored
        authored[Manifest.authoredPerBand] = authored[0]
        let manifest: Manifest = try Manifest(id: standard.id, seed: standard.seed, shapes: shapes,
                                              authored: authored)
        let found: FountainCurriculumError? = Self.refusal { () throws(FountainCurriculumError) in
            _ = try Compiler.compile(manifest)
        }
        #expect(found?.reasonCode == "r3-g07.curriculum")
        let expected: FountainCurriculumError = .exhausted(band: 1, level: Manifest.perBand,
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
            let decoded: Result<Curriculum, FountainCurriculumError> = Result { () throws(FountainCurriculumError) in
                try Curriculum.decode(catalog.encoded())
            }
            #expect((try? decoded.get()) == catalog)
        }
    }

    @Test func standardManifestShape() {
        let standard: Manifest = Manifest.standard
        #expect(standard.id == "bessel-fountain")
        #expect(standard.seed == 0x4245_5353_454C_464E)
        #expect(Curriculum.schema == 1)
        #expect(Curriculum.resourceName == "BesselFountainCurriculum")
        #expect(standard.shapes.count == 5)
        #expect(standard.authored.count == 10)
        var names: [String] = []
        for shape in standard.shapes { names.append(shape.name) }
        let expectedNames: [String] = ["one-crown", "two-slots", "mode-dials", "binding-pump", "wide-basins"]
        #expect(names == expectedNames)
        // The spec's band table (research D6: no band narrowed); half-widths in units of 32.
        let rings: [[Int]] = [[8], [8], [8, 12], [12], [12, 16]]
        let slots: [ClosedRange<Int>] = [1...1, 2...2, 2...3, 3...3, 3...4]
        let adjustable: [ClosedRange<Int>] = [1...1, 2...2, 2...2, 2...3, 3...3]
        let full: [ClosedRange<Int>] = [0...0, 0...0, 1...1, 1...2, 1...2]
        let modes: [ClosedRange<Int>] = [1...1, 1...1, 2...3, 2...4, 2...5]
        let fixed: [ClosedRange<Int>] = [0...0, 0...0, 0...1, 0...1, 0...1]
        let limit: [ClosedRange<Int>] = [1...2, 2...2, 2...2, 2...3, 2...3]
        let binds: [Bool] = [false, false, false, true, true]
        let crowns: [ClosedRange<Int>] = [1...2, 2...3, 2...4, 3...5, 4...6]
        let halfWidth: [ClosedRange<Int>] = [4...12, 4...12, 3...8, 2...6, 2...6]
        let lids: [ClosedRange<Int>] = [0...0, 0...1, 1...2, 1...3, 2...4]
        let moves: [ClosedRange<Int>] = [1...3, 2...5, 3...7, 4...9, 5...12]
        let slack: [Int] = [4, 3, 3, 2, 2]
        for band in 0..<standard.shapes.count {
            let shape: FountainBandShape = standard.shapes[band]
            #expect(shape.rings == rings[band], "band \(band)")
            #expect(shape.slots == slots[band], "band \(band)")
            #expect(shape.adjustable == adjustable[band], "band \(band)")
            #expect(shape.full == full[band], "band \(band)")
            #expect(shape.modes == modes[band], "band \(band)")
            #expect(shape.fixed == fixed[band], "band \(band)")
            #expect(shape.limit == limit[band], "band \(band)")
            #expect(shape.binds == binds[band], "band \(band)")
            #expect(shape.crowns == crowns[band], "band \(band)")
            #expect(shape.halfWidth == halfWidth[band], "band \(band)")
            #expect(shape.lids == lids[band], "band \(band)")
            #expect(shape.moves == moves[band], "band \(band)")
            #expect(shape.slack == slack[band], "band \(band)")
            #expect(shape.attempts >= 1 && shape.attempts <= 10_000, "band \(band)")
        }
        var ideas: [FountainIdea?] = []
        for recipe in standard.authored { ideas.append(recipe.idea) }
        let expected: [FountainIdea?] = [.oneCrown, .lower, .twoSlots, .lid, .modeDial, .fixedSlot, .pumpBinds,
                                         .trough, .wideBasin, .practice]
        #expect(ideas == expected)
        for index in 0..<standard.authored.count {
            let recipe: FountainRecipe = standard.authored[index]
            let note: String = recipe.note ?? ""
            #expect(!note.isEmpty && note.count <= Manifest.maxNoteLength, "\(note)")
            #expect(recipe.modes.count == recipe.kinds.count, "authored \(index)")
            #expect(recipe.target.count == recipe.kinds.count && recipe.start.count == recipe.kinds.count,
                    "authored \(index)")
            for slot in 0..<recipe.kinds.count where recipe.kinds[slot] == .fixed {
                #expect(recipe.target[slot] == recipe.start[slot], "authored \(index) fixed slot \(slot)")
            }
        }
    }
}
