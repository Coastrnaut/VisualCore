// HarmonicHelixCurriculumTests — feature R03-G01-03 T-R03G0103-006 (agent B) (FR-R03G0103-001, 002, 005 … 012;
// SC-R03G0103-001 … 008; clarifications 1 … 5; research D4, D5; contracts/curriculum.md). The standard manifest is
// compiled once per process (a shared static; `PROBE curriculum-compile-seconds <s>`, no time assertion) and checked:
// 100 entries, 20 per band in band order, ids hh-001 … hh-100, variety from the planner's palettes and ranges; every
// stored witness verifies with `HarmonicHelixReplay.verify` within the level's budget and its contrast breaks the
// solution with the stored block; 0 duplicate fingerprints and geometry keys; on every level a per-spiral brute force
// with `spiralHolds` finds exactly one solving setting at each spiral's minimal distance (summing to the moves), and on
// levels with at most 4,096 settings a full brute force with `judge` only finds exactly one solving setting at the
// minimal distance and none closer; `solveDetailed` ties are all 1; `PuzzleValidator.certify` with the level's own
// `HarmonicHelixPuzzle` is valid with shortest == moves on levels with at most 4,096 settings; the digest equals a
// pinned constant (pinned 2026-12-03 after three agreeing host runs; the test prints the digest as a PROBE); the
// bundled resource equals a fresh `encoded()` byte for byte (with `VC_WRITE_CURRICULUM=<path>` the fresh bytes are
// written there instead); `decode(encoded())` round trips; another seed changes the first drawn recipe of every
// generated position and no authored entry; the first 2 entries of each band are the authored recipes in order with
// idea and note, and no entry uses an idea before its introduction; generated moves never decrease within a band and
// the band medians rise strictly; 8 refusals carry "r3-g01.curriculum"; and an impossible band 1 fails with
// `.exhausted` and its rejection counts.
// Explicit types, plain loops.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import HarmonicHelixCore

@Suite struct HarmonicHelixCurriculumTests {
    typealias Curriculum = HelixCurriculum
    typealias Manifest = HelixCurriculumManifest
    typealias Compiler = HarmonicHelixCompiler
    typealias Level = HarmonicHelixLevel

    /// The pinned catalog digest, recorded after two agreeing host runs (T-R03G0103-009).
    static let pinnedDigest: String = "de1d4917ebed5c00ca88b9e3dabc335819b8df9a095376cd6a7cdedc48b80cb2"
    /// The largest setting count of a level checked by the full brute force (SC-R03G0103-002).
    static let bruteForceCap: Int = 4_096
    /// The largest setting count of a level certified with `PuzzleValidator` (clarification 2).
    static let certifyCap: Int = 4_096
    /// The variety palettes of research D5.
    static let palettes: Set<String> = ["aurora", "ember", "tide", "verdant", "dusk"]
    /// The variety ranges of research D5.
    static let varietyRanges: [String: ClosedRange<Double>] = [
        "glow": 0.6...1.0, "hueShift": -0.08...0.08, "braidTwist": 0.0...0.3,
    ]
    /// The catalog index at which each idea is introduced (spec clarification 3, FR-R03G0103-008).
    static let introductions: [HelixIdea: Int] = [
        .oneDial: 0, .ringOrder: 1, .twoDials: 20, .volume: 21, .twoSpirals: 40, .threeSpirals: 60, .spin: 80,
    ]

    // MARK: Shared compilations

    /// The standard catalog, compiled once per process.
    static let compiled: Result<Curriculum, HelixCurriculumError> = timedCompile(Manifest.standard,
                                                                                 probe: "curriculum-compile-seconds")

    /// Compiles `manifest`, printing `PROBE <probe> <seconds>` measured with `ContinuousClock`.
    static func timedCompile(_ manifest: Manifest, probe: String) -> Result<Curriculum, HelixCurriculumError> {
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let result: Result<Curriculum, HelixCurriculumError>
        do {
            result = .success(try Compiler.compile(manifest))
        } catch {
            result = .failure(error)
        }
        print("PROBE \(probe) \(seconds(clock.now - started))")
        return result
    }

    /// A duration in seconds with three decimals.
    static func seconds(_ duration: Duration) -> String {
        let value: Double = Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18
        return String(format: "%.3f", value)
    }

    /// The standard catalog, or its compile error.
    static func catalog() throws -> Curriculum {
        try compiled.get()
    }

    /// The standard manifest with seed standard.seed XOR 1 (same shapes and authored recipes).
    static func otherSeedManifest() -> Manifest {
        let standard: Manifest = Manifest.standard
        do {
            return try Manifest(id: standard.id, seed: standard.seed ^ 1, shapes: standard.shapes,
                                authored: standard.authored)
        } catch {
            preconditionFailure("the reseeded manifest is valid: \(error)")
        }
    }

    // MARK: Helpers

    /// The id of catalog index `index`: "hh-" and index + 1 in three digits.
    static func levelID(_ index: Int) -> String {
        let number: String = String(index + 1)
        return "hh-" + String(repeating: "0", count: max(0, 3 - number.count)) + number
    }

    /// The dials' start steps.
    static func starts(_ level: Level) -> [Int] {
        var result: [Int] = []
        for dial in level.dials { result.append(dial.start) }
        return result
    }

    /// The product of all dial steps, or nil beyond `Int`.
    static func settingsCount(_ level: Level) -> Int? {
        var product: Int = 1
        for dial in level.dials {
            let (next, overflow): (Int, Bool) = product.multipliedReportingOverflow(by: dial.steps)
            if overflow { return nil }
            product = next
        }
        return product
    }

    /// The total circular distance between two settings.
    static func distance(_ level: Level, _ a: [Int], _ b: [Int]) -> Int {
        var total: Int = 0
        for index in 0..<level.dials.count {
            let steps: Int = level.dials[index].steps
            let forward: Int = ((b[index] - a[index]) % steps + steps) % steps
            total += min(forward, steps - forward)
        }
        return total
    }

    /// The witness stored in `entry`, as `HarmonicHelixReplay.verify` takes it.
    static func witness(_ entry: HelixCurriculumEntry) -> HelixWitness {
        HelixWitness(target: entry.target, turns: entry.turns, moves: entry.moves,
                     solvingSettings: entry.solvingSettings, work: 0, contrast: entry.contrast,
                     noContrast: entry.contrast == nil)
    }

    /// The refusal `body` throws, or nil when it succeeds.
    static func refusal(_ body: () throws(HelixCurriculumError) -> Void) -> HelixCurriculumError? {
        do {
            try body()
            return nil
        } catch {
            return error
        }
    }

    /// `shape` with another move range, step list and attempt count.
    static func reshaped(_ shape: HelixBandShape, moves: ClosedRange<Int>, steps: [Int],
                         attempts: Int) -> HelixBandShape {
        HelixBandShape(name: shape.name, spirals: shape.spirals, dialsPerSpiral: shape.dialsPerSpiral, steps: steps,
                       maxSettingsPerSpiral: shape.maxSettingsPerSpiral, ringsPerSpiral: shape.ringsPerSpiral,
                       volumes: shape.volumes, spin: shape.spin, moves: moves, slack: shape.slack,
                       harmonics: shape.harmonics, samples: shape.samples, attempts: attempts)
    }

    /// `recipe` with another note.
    static func renoted(_ recipe: HelixRecipe, note: String?) -> HelixRecipe {
        HelixRecipe(spirals: recipe.spirals, dials: recipe.dials, target: recipe.target,
                    ringSamples: recipe.ringSamples, ringMargin: recipe.ringMargin, volumes: recipe.volumes,
                    spin: recipe.spin, slack: recipe.slack, idea: recipe.idea, note: note)
    }

    /// The median of `values` (non-empty).
    static func median(_ values: [Int]) -> Double {
        let sorted: [Int] = values.sorted()
        let middle: Int = sorted.count / 2
        if sorted.count % 2 == 1 { return Double(sorted[middle]) }
        return Double(sorted[middle - 1] + sorted[middle]) / 2
    }

    // MARK: Catalog (SC-001, SC-003)

    @Test func catalogShapeAndIDs() throws {
        let catalog: Curriculum = try Self.catalog()
        #expect(catalog.id == "harmonic-helix")
        #expect(catalog.seed == 0x4848_4C58_4355_5252)
        #expect(catalog.entries.count == 5 * Manifest.perBand)
        for i in 0..<catalog.entries.count {
            let entry: HelixCurriculumEntry = catalog.entries[i]
            #expect(entry.index == i)
            #expect(entry.band == i / Manifest.perBand)
            #expect(entry.level.id == Self.levelID(i))
            #expect(Self.palettes.contains(entry.palette), "\(entry.level.id) palette \(entry.palette)")
            #expect(Set(entry.variety.keys) == Set(Self.varietyRanges.keys), "\(entry.level.id)")
            for (name, range) in Self.varietyRanges {
                let value: Double = entry.variety[name] ?? .nan
                #expect(range.contains(value), "\(entry.level.id) \(name) \(value)")
            }
        }
        #expect(Self.levelID(0) == "hh-001")
        #expect(Self.levelID(99) == "hh-100")
    }

    @Test func everyWitnessVerifiesWithinBudget() throws {
        let catalog: Curriculum = try Self.catalog()
        for entry in catalog.entries {
            let id: String = entry.level.id
            #expect(entry.moves == entry.turns.count, "\(id)")
            #expect(entry.moves >= 1, "\(id)")
            #expect(entry.moves <= entry.level.budget, "\(id)")
            #expect(entry.solvingSettings >= 1, "\(id)")
            #expect(HarmonicHelixReplay.verify(entry.level, witness: Self.witness(entry)), "\(id)")
            #expect(HarmonicHelixField.judge(entry.level, steps: entry.target).isSolved, "\(id)")
            guard let contrast = entry.contrast else {
                Issue.record("\(id) has no contrast")
                continue
            }
            var turned: [Int] = entry.target
            let steps: Int = entry.level.dials[contrast.move.dial].steps
            turned[contrast.move.dial] = ((turned[contrast.move.dial] + contrast.move.delta) % steps + steps) % steps
            let judgement: HelixJudgement = HarmonicHelixField.judge(entry.level, steps: turned)
            #expect(!judgement.isSolved, "\(id)")
            #expect(HarmonicHelixPlay.block(of: judgement) == contrast.reason, "\(id)")
        }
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

    // MARK: Uniqueness (SC-002)

    @Test(arguments: 0..<100) func uniqueMinimalAnswer(index: Int) throws {
        let catalog: Curriculum = try Self.catalog()
        try #require(index < catalog.entries.count)
        let entry: HelixCurriculumEntry = catalog.entries[index]
        let level: Level = entry.level
        let start: [Int] = Self.starts(level)

        let detailed: (HelixSolveResult, [Int]) = try HarmonicHelixSolver.solveDetailed(
            level, budget: Compiler.workBudget)
        guard case .solved(let solved) = detailed.0 else {
            Issue.record("\(level.id) does not solve: \(detailed.0)")
            return
        }
        #expect(solved.target == entry.target, "\(level.id)")
        #expect(solved.moves == entry.moves, "\(level.id)")
        #expect(detailed.1.count == level.spirals.count, "\(level.id)")
        for ties in detailed.1 { #expect(ties == 1, "\(level.id) ties \(detailed.1)") }

        // Per spiral (every level): enumerate the spiral's own dials with `spiralHolds`, the other dials at the start;
        // exactly one solving setting at that spiral's minimal distance, equal to the target's part, and the minima
        // sum to the stored moves. `judge` == AND of `spiralHolds` is proven by R03-G01-02.
        var minimalSum: Int = 0
        for spiral in 0..<level.spirals.count {
            var dials: [Int] = []
            for d in 0..<level.dials.count where level.dials[d].spiral == spiral { dials.append(d) }
            var product: Int = 1
            for d in dials { product *= level.dials[d].steps }
            var probe: [Int] = start
            var values: [Int] = [Int](repeating: 0, count: dials.count)
            var best: Int = Int.max
            var bestSettings: [[Int]] = []
            for _ in 0..<product {
                for i in 0..<dials.count { probe[dials[i]] = values[i] }
                if HarmonicHelixField.spiralHolds(level, spiral: spiral, steps: probe) {
                    var d: Int = 0
                    for i in 0..<dials.count {
                        d += HarmonicHelixSolver.circularDistance(start[dials[i]], values[i],
                                                                  steps: level.dials[dials[i]].steps)
                    }
                    if d < best {
                        best = d
                        bestSettings = [values]
                    } else if d == best {
                        bestSettings.append(values)
                    }
                }
                var i: Int = dials.count - 1
                while i >= 0 {
                    values[i] += 1
                    if values[i] < level.dials[dials[i]].steps { break }
                    values[i] = 0
                    i -= 1
                }
            }
            var expected: [Int] = []
            for d in dials { expected.append(entry.target[d]) }
            #expect(bestSettings == [expected], "\(level.id) spiral \(spiral): minimal settings \(bestSettings)")
            minimalSum += best == Int.max ? 0 : best
        }
        #expect(minimalSum == entry.moves, "\(level.id): per-spiral minima sum \(minimalSum)")

        guard let count = Self.settingsCount(level), count <= Self.bruteForceCap else { return }
        var setting: [Int] = [Int](repeating: 0, count: level.dials.count)
        var closer: Int = 0
        var atMinimum: [[Int]] = []
        for _ in 0..<count {
            let d: Int = Self.distance(level, start, setting)
            if d <= entry.moves && HarmonicHelixField.judge(level, steps: setting).isSolved {
                if d < entry.moves { closer += 1 } else { atMinimum.append(setting) }
            }
            var dial: Int = 0
            while dial < setting.count {
                setting[dial] += 1
                if setting[dial] < level.dials[dial].steps { break }
                setting[dial] = 0
                dial += 1
            }
        }
        #expect(closer == 0, "\(level.id): \(closer) solving settings closer than \(entry.moves)")
        #expect(atMinimum == [entry.target], "\(level.id): minimal solving settings \(atMinimum)")
    }

    @Test(arguments: 0..<100) func certifiedWithItsOwnPuzzle(index: Int) throws {
        let catalog: Curriculum = try Self.catalog()
        try #require(index < catalog.entries.count)
        let entry: HelixCurriculumEntry = catalog.entries[index]
        guard let count = Self.settingsCount(entry.level), count <= Self.certifyCap else { return }
        let puzzle: HarmonicHelixPuzzle = HarmonicHelixPuzzle(level: entry.level)
        let budget: FairnessBudget = try FairnessBudget(minLength: 1, maxLength: entry.moves)
        let puzzleLevel: PuzzleLevel<HarmonicHelixPuzzle> = try PuzzleLevel<HarmonicHelixPuzzle>(
            rulesID: puzzle.rulesID, start: Self.starts(entry.level), solution: entry.turns, budget: budget)
        let certificate: PuzzleCertificate = PuzzleValidator.certify(puzzleLevel, rules: puzzle)
        #expect(certificate.verdict == .valid, "\(entry.level.id)")
        #expect(certificate.shortest == entry.moves, "\(entry.level.id)")
    }

    // MARK: Digest and resource (SC-004)

    @Test func digestIsPinned() throws {
        let catalog: Curriculum = try Self.catalog()
        let digest: String = catalog.digest
        print("PROBE curriculum-digest \(digest)")
        #expect(digest.count == 64)
        if Self.pinnedDigest == "RECORD" {
            Issue.record("catalog digest not pinned yet: \(digest)")
        } else {
            #expect(digest == Self.pinnedDigest)
        }
    }

    @Test func resourceEqualsFreshCompile() throws {
        let catalog: Curriculum = try Self.catalog()
        let fresh: Data = catalog.encoded()
        print("PROBE curriculum-bytes \(fresh.count)")
        if let path = ProcessInfo.processInfo.environment["VC_WRITE_CURRICULUM"], !path.isEmpty {
            try fresh.write(to: URL(fileURLWithPath: path))
            print("PROBE curriculum-written \(fresh.count)")
            return
        }
        let stored: Data = try Curriculum.resourceData()
        #expect(stored == fresh, "the bundled resource differs from a fresh compile")
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let loaded: Curriculum = try Curriculum.load()
        print("PROBE curriculum-load-seconds \(Self.seconds(clock.now - started))")
        #expect(loaded.encoded() == fresh)
        #expect(loaded == catalog)
    }

    @Test func encodingRoundTrips() throws {
        let catalog: Curriculum = try Self.catalog()
        let data: Data = catalog.encoded()
        #expect(data.last == 0x0A)
        let decoded: Curriculum = try Curriculum.decode(data)
        #expect(decoded == catalog)
        #expect(decoded.encoded() == data)
        #expect(decoded.digest == catalog.digest)
        for index in 0..<decoded.entries.count {
            #expect(decoded.entries[index].level.fingerprint == catalog.entries[index].level.fingerprint)
        }
    }

    private static func firstDrawn(_ shape: HelixBandShape, seed: UInt64, index: Int) -> HelixRecipe? {
        let levelSeed: UInt64 = SeedDerivation.derive(seed, index: UInt64(index))
        for attempt in 0..<max(0, shape.attempts) {
            var random: SeededRandom = SeededRandom(seed: SeedDerivation.derive(levelSeed, index: UInt64(attempt)))
            if let recipe = Compiler.generate(shape, random: &random) { return recipe }
        }
        return nil
    }

    @Test func anotherSeedChangesOnlyGeneratedLevels() throws {
        // Generated level i draws attempt k from SeededRandom(derive(derive(seed, i), k)); authored levels use no draw.
        // So another seed changes the first drawn recipe of every generated position and no authored entry (a draw may
        // be refused before a recipe exists, so the first attempt that yields one is compared).
        let catalog: Curriculum = try Self.catalog()
        let other: Manifest = Self.otherSeedManifest()
        var differing: Int = 0
        var generated: Int = 0
        for index in 0..<catalog.entries.count {
            let band: Int = index / Manifest.perBand
            if index % Manifest.perBand < Manifest.authoredPerBand {
                let recipe: HelixRecipe = Manifest.standard.authored[band * Manifest.authoredPerBand
                                                                     + index % Manifest.perBand]
                let rebuilt: Level = try Compiler.level(from: recipe, id: catalog.entries[index].level.id,
                                                        budget: catalog.entries[index].level.budget)
                #expect(rebuilt == catalog.entries[index].level, "\(rebuilt.id)")
                continue
            }
            generated += 1
            let shape: HelixBandShape = Manifest.standard.shapes[band]
            let first: HelixRecipe? = Self.firstDrawn(shape, seed: Manifest.standard.seed, index: index)
            let second: HelixRecipe? = Self.firstDrawn(shape, seed: other.seed, index: index)
            #expect(first != nil && second != nil, "position \(index)")
            if first != second { differing += 1 }
        }
        #expect(generated == 90)
        #expect(differing == generated)
    }

    // MARK: Teaching (SC-005)

    @Test func authoredLevelsOpenEachBand() throws {
        let catalog: Curriculum = try Self.catalog()
        let authored: [HelixRecipe] = Manifest.standard.authored
        for band in 0..<5 {
            for position in 0..<Manifest.perBand {
                let entry: HelixCurriculumEntry = catalog.entries[band * Manifest.perBand + position]
                guard position < Manifest.authoredPerBand else {
                    #expect(entry.idea == nil && entry.note == nil, "\(entry.level.id)")
                    continue
                }
                let recipe: HelixRecipe = authored[band * Manifest.authoredPerBand + position]
                #expect(entry.idea != nil && entry.idea == recipe.idea, "\(entry.level.id)")
                #expect(entry.note != nil && entry.note == recipe.note, "\(entry.level.id)")
                #expect((entry.note ?? "").count <= Manifest.maxNoteLength, "\(entry.level.id)")
                let rebuilt: Level = try Compiler.level(from: recipe, id: entry.level.id, budget: entry.level.budget)
                #expect(rebuilt == entry.level, "\(entry.level.id)")
            }
        }
    }

    @Test func noIdeaBeforeItsIntroduction() throws {
        let catalog: Curriculum = try Self.catalog()
        for (idea, index) in Self.introductions {
            #expect(catalog.entries[index].idea == idea, "\(idea) is introduced at \(index)")
        }
        for entry in catalog.entries {
            for idea in Compiler.ideas(of: entry.level) where idea != .practice {
                let introduced: Int = Self.introductions[idea] ?? Int.max
                #expect(introduced <= entry.index, "\(entry.level.id) uses \(idea) before \(introduced)")
            }
        }
    }

    // MARK: Progression (SC-006)

    @Test func movesRiseWithinAndAcrossBands() throws {
        let catalog: Curriculum = try Self.catalog()
        var medians: [Double] = []
        for band in 0..<5 {
            var moves: [Int] = []
            for position in Manifest.authoredPerBand..<Manifest.perBand {
                moves.append(catalog.entries[band * Manifest.perBand + position].moves)
            }
            for i in 1..<moves.count {
                #expect(moves[i - 1] <= moves[i], "band \(band) moves \(moves)")
            }
            let shape: HelixBandShape = Manifest.standard.shapes[band]
            for value in moves { #expect(shape.moves.contains(value), "band \(band) moves \(value)") }
            medians.append(Self.median(moves))
        }
        print("PROBE curriculum-band-medians \(medians)")
        for band in 1..<medians.count {
            #expect(medians[band - 1] < medians[band], "medians \(medians)")
        }
    }

    // MARK: Refusals and exhaustion (SC-007)

    @Test func refusalsCarryTheReasonCode() {
        let standard: Manifest = Manifest.standard
        var shapes4: [HelixBandShape] = standard.shapes
        shapes4.removeLast()
        var authored9: [HelixRecipe] = standard.authored
        authored9.removeLast()
        var longNote: [HelixRecipe] = standard.authored
        longNote[0] = Self.renoted(longNote[0], note: String(repeating: "n", count: 81))
        var badSteps: [HelixBandShape] = standard.shapes
        badSteps[0] = Self.reshaped(badSteps[0], moves: badSteps[0].moves, steps: [64], attempts: badSteps[0].attempts)

        let empty: Curriculum = Curriculum(id: "refusal", seed: 1, entries: [], rejections: [:])
        let text: String = String(decoding: empty.encoded(), as: UTF8.self)
        let schemaTwo: Data = Data(text.replacingOccurrences(of: "\"schema\":1", with: "\"schema\":2").utf8)
        let zeros: String = String(repeating: "0", count: 64)
        let tampered: Data = Data(text.replacingOccurrences(of: empty.digest, with: zeros).utf8)
        let malformed: Data = Data("{\"schema\":1,\"entries\":[".utf8)

        var cases: [(HelixCurriculumError?, HelixCurriculumError)] = []
        cases.append((Self.refusal { () throws(HelixCurriculumError) in
            _ = try Manifest(id: "Harmonic_Helix", seed: 1, shapes: standard.shapes, authored: standard.authored)
        }, .manifest("id")))
        cases.append((Self.refusal { () throws(HelixCurriculumError) in
            _ = try Manifest(id: "harmonic-helix", seed: 1, shapes: shapes4, authored: standard.authored)
        }, .manifest("shapes")))
        cases.append((Self.refusal { () throws(HelixCurriculumError) in
            _ = try Manifest(id: "harmonic-helix", seed: 1, shapes: standard.shapes, authored: authored9)
        }, .manifest("authored")))
        cases.append((Self.refusal { () throws(HelixCurriculumError) in
            _ = try Manifest(id: "harmonic-helix", seed: 1, shapes: standard.shapes, authored: longNote)
        }, .recipe(index: 0, reason: "note")))
        cases.append((Self.refusal { () throws(HelixCurriculumError) in
            _ = try Manifest(id: "harmonic-helix", seed: 1, shapes: badSteps, authored: standard.authored)
        }, .shape(band: 0, reason: "steps")))
        cases.append((Self.refusal { () throws(HelixCurriculumError) in _ = try Curriculum.decode(schemaTwo) },
                      .schema(2)))
        cases.append((Self.refusal { () throws(HelixCurriculumError) in _ = try Curriculum.decode(tampered) },
                      .digest))
        cases.append((Self.refusal { () throws(HelixCurriculumError) in _ = try Curriculum.decode(malformed) },
                      .resource))

        #expect(cases.count >= 6)
        for (found, expected) in cases {
            #expect(found == expected)
            #expect(found?.reasonCode == "r3-g01.curriculum")
        }
        let accepted: HelixCurriculumError? = Self.refusal { () throws(HelixCurriculumError) in
            _ = try Curriculum.decode(empty.encoded())
        }
        #expect(accepted == nil)
    }

    @Test func impossibleBandIsExhausted() throws {
        let standard: Manifest = Manifest.standard
        var shapes: [HelixBandShape] = standard.shapes
        // One dial of 16 steps is at most 8 moves from any target, so 25 … 30 moves cannot be drawn.
        shapes[0] = Self.reshaped(shapes[0], moves: 25...30, steps: [16], attempts: 3)
        let manifest: Manifest = try Manifest(id: standard.id, seed: standard.seed, shapes: shapes,
                                              authored: standard.authored)
        let found: HelixCurriculumError? = Self.refusal { () throws(HelixCurriculumError) in
            _ = try Compiler.compile(manifest)
        }
        #expect(found == .exhausted(band: 0, level: 2, rejections: ["noCandidate": 3]))
        #expect(found?.reasonCode == "r3-g01.curriculum")
    }

    @Test func standardManifestShape() {
        let standard: Manifest = Manifest.standard
        #expect(standard.id == "harmonic-helix")
        #expect(standard.seed == 0x4848_4C58_4355_5252)
        #expect(standard.shapes.count == 5)
        #expect(standard.authored.count == 10)
        var names: [String] = []
        for shape in standard.shapes { names.append(shape.name) }
        #expect(names == ["first-turn", "two-dials", "two-spirals", "three-spirals", "spin"])
        var ideas: [HelixIdea?] = []
        for recipe in standard.authored { ideas.append(recipe.idea) }
        let expected: [HelixIdea?] = [.oneDial, .ringOrder, .twoDials, .volume, .twoSpirals, .practice,
                                      .threeSpirals, .practice, .spin, .practice]
        #expect(ideas == expected)
    }
}
