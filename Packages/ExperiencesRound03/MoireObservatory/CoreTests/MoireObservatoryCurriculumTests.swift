// MoireObservatoryCurriculumTests — feature R03-G22-03 T-R03G2203-018, 021, 025, 029 (agent E) (User Stories 1 … 4;
// FR-R03G2203-001, 002, 003, 005, 006, 007, 008, 010, 011; SC-R03G2203-001 … 006; contracts/compiler.md,
// contracts/catalog-resource.md; data-model.md). The catalog under test is the bundled resource, decoded once per
// process in ``MoireObservatoryCurriculumTests/stored`` (also read by the oracle and recompile suites).
//
// Catalog (T-018): 100 levels mo-001 … mo-100 in five bands of 20, each inside its band shape; the generated moves of
// a band never decrease and the band medians are 2, 3, 4, 5, 6; budget = moves + slack; every witness verifies; world,
// tier, palette and variety follow the plan. Digest (T-021): rebuilt here by hand, compared with the pin once the pin
// no longer reads "RECORD"; canonical bytes; band 1 compiled twice; the seed + 1 fixture. Proofs (T-025): one case per
// `ProofRange`. Teaching (T-029): the ten authored levels and the use of the ideas.
//
// The band shapes, the authored rows and the idea rules are written out here from data-model.md and spec.md §Ideas, so
// that a wrong manifest or idea function fails. Seconds are printed, never asserted.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import MoireObservatoryCore

/// A band and a range of its band-order positions 0 … 19 that one proof case checks.
struct ProofRange: Sendable, CustomTestStringConvertible {
    /// The band index 0 … 4.
    let band: Int
    /// The positions within the band, inside 0 … 19.
    let slots: ClosedRange<Int>

    var testDescription: String { "band \(band) slots \(slots.lowerBound)…\(slots.upperBound)" }
}

@Suite struct MoireObservatoryCurriculumTests {
    typealias Curriculum = MoireObservatoryCurriculum
    typealias Manifest = MoireObservatoryCurriculumManifest
    typealias Compiler = MoireObservatoryCompiler
    typealias Entry = MoireObservatoryCurriculumEntry
    typealias Level = MoireObservatoryLevel
    typealias Idea = MoireObservatoryIdea
    typealias Failure = MoireObservatoryCurriculumError

    // MARK: Pins and expected values

    /// The catalog digest pin (research D9): "RECORD" until two agreeing host runs; only the lead replaces it.
    static let pinnedDigest: String = "ab7c58365f08c5a5e7cf9b1b94ab810ec2af23122f0ef899641db2e73a6fd26b"
    /// The model's catalog digest (contracts/compiler.md §Fixtures): a prediction, compared by the pin-set suite.
    static let modelDigest: String = "ab7c58365f08c5a5e7cf9b1b94ab810ec2af23122f0ef899641db2e73a6fd26b"
    /// The most solver work of a level in the model.
    static let modelMostWork: Int = 281

    /// The proof cases, one per band.
    static let proofRanges: [ProofRange] = [
        ProofRange(band: 0, slots: 0...19),
        ProofRange(band: 1, slots: 0...19),
        ProofRange(band: 2, slots: 0...19),
        ProofRange(band: 3, slots: 0...19),
        ProofRange(band: 4, slots: 0...19),
    ]

    /// One row of data-model.md §Band shapes: what a stored level of the band may be.
    struct BandRow {
        let layers: Int
        let locks: ClosedRange<Int>
        let sides: ClosedRange<Int>
        let periods: ClosedRange<Int>
        let targets: ClosedRange<Int>
        let mostAllowance: Int
        let mostForbidden: Int
        let moves: ClosedRange<Int>
        let slack: Int
        let attempts: Int
    }

    /// The five rows of data-model.md §Band shapes.
    static let bandRows: [BandRow] = [
        BandRow(layers: 2, locks: 0...0, sides: 4...6, periods: 3...4, targets: 1...4, mostAllowance: 0,
                mostForbidden: 0, moves: 1...2, slack: 3, attempts: 2_000),
        BandRow(layers: 3, locks: 0...0, sides: 5...7, periods: 3...4, targets: 1...4, mostAllowance: 0,
                mostForbidden: 3, moves: 2...3, slack: 3, attempts: 4_000),
        BandRow(layers: 3, locks: 1...1, sides: 6...8, periods: 3...4, targets: 2...4, mostAllowance: 2,
                mostForbidden: 4, moves: 4...4, slack: 3, attempts: 6_000),
        BandRow(layers: 3, locks: 0...1, sides: 9...12, periods: 3...6, targets: 2...4, mostAllowance: 3,
                mostForbidden: 5, moves: 5...5, slack: 2, attempts: 8_000),
        BandRow(layers: 4, locks: 1...1, sides: 9...12, periods: 3...6, targets: 2...8, mostAllowance: 4,
                mostForbidden: 6, moves: 6...6, slack: 2, attempts: 10_000),
    ]

    /// One row of data-model.md §Authored.
    struct AuthoredRow {
        let idea: Idea
        let search: Int
        let width: Int
        let height: Int
        let moves: Int
        let note: String
    }

    /// The ten rows of data-model.md §Authored, in recipe order.
    static let authoredRows: [AuthoredRow] = [
        AuthoredRow(idea: .turn, search: 20, width: 5, height: 6, moves: 1,
                    note: "Turn a lattice until its lines cross on every marked star."),
        AuthoredRow(idea: .slide, search: 19, width: 5, height: 5, moves: 2,
                    note: "Slide a lattice: its lines shift sideways without turning."),
        AuthoredRow(idea: .trio, search: 0, width: 5, height: 7, moves: 3,
                    note: "Three lattices now: a star shines only where all three cross."),
        AuthoredRow(idea: .veil, search: 6, width: 7, height: 7, moves: 3,
                    note: "A veiled point must stay dark: no star may shine there."),
        AuthoredRow(idea: .lock, search: 4, width: 8, height: 8, moves: 4,
                    note: "A locked lattice never moves: tune the others around it."),
        AuthoredRow(idea: .stray, search: 7, width: 6, height: 6, moves: 4,
                    note: "A few stray stars may shine, up to the allowance shown."),
        AuthoredRow(idea: .wide, search: 263, width: 9, height: 9, moves: 5,
                    note: "The sky is wider now: the same rules over more points."),
        AuthoredRow(idea: .fine, search: 0, width: 10, height: 9, moves: 5,
                    note: "A period of five or six spaces a lattice's lines further apart."),
        AuthoredRow(idea: .quartet, search: 6, width: 12, height: 10, moves: 6,
                    note: "Four lattices: every one must cross on each marked star."),
        AuthoredRow(idea: .cluster, search: 7, width: 10, height: 12, moves: 6,
                    note: "Five or more marked stars: reveal the whole constellation."),
    ]

    /// The band index that introduces each idea (spec §Ideas).
    static let introduction: [Idea: Int] = [
        .turn: 0, .slide: 0, .trio: 1, .veil: 1, .lock: 2, .stray: 2, .wide: 3, .fine: 3, .quartet: 4, .cluster: 4,
    ]

    /// The number of levels that use each idea (model; research D11).
    static let ideaUse: [Idea: Int] = [
        .turn: 96, .slide: 92, .trio: 80, .veil: 59, .lock: 40, .stray: 34, .wide: 40, .fine: 38, .quartet: 20,
        .cluster: 2,
    ]

    // MARK: The stored catalog

    /// The stored catalog, decoded once per process.
    static let stored: Result<MoireObservatoryCurriculum, MoireObservatoryCurriculumError> = Result {
        () throws(MoireObservatoryCurriculumError) in
        try MoireObservatoryCurriculum.load()
    }

    /// The stored catalog with its 100 entries, or its load error.
    static func catalog() throws -> Curriculum {
        let catalog: Curriculum = try stored.get()
        try #require(catalog.entries.count == 100, "the catalog has \(catalog.entries.count) entries")
        return catalog
    }

    // MARK: Helpers

    /// A duration in seconds with three decimals.
    static func seconds(_ duration: Duration) -> String {
        let value: Double = Double(duration.components.seconds) + Double(duration.components.attoseconds) / 1e18
        return String(format: "%.3f", value)
    }

    /// The number of dials in which two settings of one level differ.
    static func distance(_ left: MoireSetting, _ right: MoireSetting) -> Int {
        var count: Int = 0
        for layer in 0..<left.rotations.count where left.rotations[layer] != right.rotations[layer] { count += 1 }
        for layer in 0..<left.offsets.count where left.offsets[layer] != right.offsets[layer] { count += 1 }
        return count
    }

    /// The witness of an entry for `MoireObservatoryReplay.verify`, its changed entries counted from the two settings.
    static func witness(_ entry: Entry) -> MoireWitness {
        MoireWitness(target: entry.target, moves: entry.moves,
                     changedEntries: distance(entry.level.startSetting, entry.target),
                     solutionCount: entry.solutionCount, work: entry.work, contrast: entry.contrast, certificate: nil,
                     contradictsFlag: false)
    }

    /// The median of `values`, a non-empty list.
    static func median(_ values: [Int]) -> Double {
        let sorted: [Int] = values.sorted()
        let middle: Int = sorted.count / 2
        if sorted.count % 2 == 1 { return Double(sorted[middle]) }
        return Double(sorted[middle - 1] + sorted[middle]) / 2
    }

    /// The fingerprint of `level` under the id "mo-key" and budget 40, built here.
    static func plainFingerprint(_ level: Level) throws -> String {
        try Level(id: "mo-key", width: level.width, height: level.height, periods: level.periods,
                  rotations: level.rotations, offsets: level.offsets, locked: level.locked, targetX: level.targetX,
                  targetY: level.targetY, forbiddenX: level.forbiddenX, forbiddenY: level.forbiddenY,
                  allowance: level.allowance, budget: 40).fingerprint
    }

    /// The ideas of spec §Ideas, written out.
    static func plainIdeas(_ entry: Entry) -> Set<Idea> {
        let level: Level = entry.level
        var used: Set<Idea> = []
        for edit in entry.moves { used.insert(edit.dial == .rotation ? .turn : .slide) }
        if level.periods.count >= 3 { used.insert(.trio) }
        if !level.forbiddenX.isEmpty { used.insert(.veil) }
        if !level.locked.isEmpty { used.insert(.lock) }
        if level.allowance >= 1 { used.insert(.stray) }
        if max(level.width, level.height) >= 9 { used.insert(.wide) }
        for period in level.periods where period >= 5 { used.insert(.fine) }
        if level.periods.count == 4 { used.insert(.quartet) }
        if level.targetX.count >= 5 { used.insert(.cluster) }
        return used
    }

    /// The refusal of `body`, or nil when it succeeds.
    static func refusal(_ body: () throws(Failure) -> Void) -> Failure? {
        let result: Result<Void, Failure> = Result { () throws(Failure) in try body() }
        guard case .failure(let error) = result else { return nil }
        return error
    }

    /// The canonical bytes of `entries` as a catalog of their own, with the standard id and seed.
    static func bytes(_ entries: [Entry]) -> Data {
        Curriculum(id: Manifest.standard.id, seed: Manifest.standard.seed, entries: entries, rejections: [:]).encoded()
    }

    // MARK: Catalog (T-R03G2203-018; SC-R03G2203-001)

    @Test func catalogHoldsOneHundredLevelsInBandOrder() throws {
        let catalog: Curriculum = try Self.catalog()
        #expect(catalog.id == "moire-observatory")
        #expect(catalog.seed == 0x0000_2882_fa55_8351)
        var slots: [[Int]] = Array(repeating: [], count: 5)
        var attempts: Int = 0
        for index in 0..<100 {
            let entry: Entry = catalog.entries[index]
            let id: String = CheckOrder.id(index)
            let position: Int = index % 20
            #expect(entry.level.id == id)
            #expect(entry.index == index, "\(id)")
            #expect(entry.band == index / 20, "\(id)")
            #expect(entry.world == index / 10 + 1, "\(id)")
            #expect(entry.tier == index / 10 + 1, "\(id)")
            #expect(entry.authored == (position < 2), "\(id)")
            #expect(entry.solutionCount == 1, "\(id)")
            #expect(entry.repairs >= 0 && entry.repairs <= 16, "\(id): repairs \(entry.repairs)")
            #expect(!entry.level.certifiedImpossible, "\(id)")
            slots[index / 20].append(entry.slot)
            if position >= 2 {
                attempts += entry.attempt
                #expect(entry.attempt >= 0 && entry.attempt < Self.bandRows[index / 20].attempts, "\(id)")
            }
        }
        for band in 0..<5 {
            #expect(Array(slots[band].prefix(2)) == [0, 1], "band \(band)")
            #expect(slots[band].sorted() == Array(0..<20), "band \(band): slots \(slots[band])")
        }
        // A generated level at attempt k had k refused attempts before it.
        var rejected: Int = 0
        for count in catalog.rejections.values { rejected += count }
        #expect(rejected == attempts)
    }

    @Test func levelsFitTheirBandShapes() throws {
        for entry in try Self.catalog().entries {
            let level: Level = entry.level
            let id: String = level.id
            let row: BandRow = Self.bandRows[entry.band]
            #expect(level.periods.count == row.layers, "\(id): layers")
            #expect(row.locks.contains(level.locked.count), "\(id): locked \(level.locked)")
            #expect(level.freeLayers.count <= 3, "\(id): free layers")
            #expect(row.sides.contains(level.width) && row.sides.contains(level.height), "\(id): sides")
            for period in level.periods { #expect(row.periods.contains(period), "\(id): period \(period)") }
            #expect(row.targets.contains(level.targetX.count), "\(id): targets")
            #expect(level.allowance <= row.mostAllowance, "\(id): allowance")
            #expect(level.forbiddenX.count <= row.mostForbidden, "\(id): forbidden points")
            #expect(row.moves.contains(entry.moveCount), "\(id): moves \(entry.moveCount)")
            #expect(entry.moveCount <= 6, "\(id): moves")
            #expect(level.budget == entry.moveCount + row.slack, "\(id): budget \(level.budget)")
        }
    }

    @Test func witnessesVerifyAndEditEachChangedDialOnce() throws {
        for entry in try Self.catalog().entries {
            let level: Level = entry.level
            let id: String = level.id
            #expect(try Level.decode(level.canonicalData()) == level, "\(id)")
            #expect(MoireObservatoryReplay.verify(level, witness: Self.witness(entry)), "\(id): verify")
            #expect(Curriculum.witness(entry).changedEntries == Self.witness(entry).changedEntries, "\(id)")
            // One edit per changed dial: free layers ascending, the rotation before the offset.
            var expected: [MoireDialEdit] = []
            for layer in 0..<level.periods.count {
                if entry.target.rotations[layer] != level.rotations[layer] {
                    expected.append(MoireDialEdit(layer: layer, dial: .rotation, value: entry.target.rotations[layer]))
                }
                if entry.target.offsets[layer] != level.offsets[layer] {
                    expected.append(MoireDialEdit(layer: layer, dial: .offset, value: entry.target.offsets[layer]))
                }
            }
            #expect(entry.moves == expected, "\(id): witness")
            #expect(entry.moveCount == expected.count, "\(id): move count")
        }
    }

    /// Generated moves never decrease within a band, ties in ascending "mo-key" fingerprint; the medians of the 20
    /// levels are 2, 3, 4, 5, 6.
    @Test func movesRiseWithinAndAcrossBands() throws {
        let entries: [Entry] = try Self.catalog().entries
        var medians: [Double] = []
        for band in 0..<5 {
            var moves: [Int] = []
            for position in 0..<20 { moves.append(entries[20 * band + position].moveCount) }
            medians.append(Self.median(moves))
            for position in 3..<20 {
                let left: Entry = entries[20 * band + position - 1]
                let right: Entry = entries[20 * band + position]
                #expect(left.moveCount <= right.moveCount, "\(right.level.id): moves decrease")
                if left.moveCount == right.moveCount {
                    let ordered: Bool = try Self.plainFingerprint(left.level) < Self.plainFingerprint(right.level)
                    #expect(ordered, "\(right.level.id): out of fingerprint order")
                }
            }
        }
        print("PROBE curriculum-band-medians \(medians) model [2.0, 3.0, 4.0, 5.0, 6.0]")
        #expect(medians == [2, 3, 4, 5, 6])
    }

    /// Palette and variety equal the planner's for the names of FR-R03G2203-011.
    @Test func varietyEqualsThePlan() throws {
        let catalog: Curriculum = try Self.catalog()
        let ranges: [VarietyRange] = [
            try VarietyRange(name: "fringeGlow", lower: 0.8, upper: 1.2),
            try VarietyRange(name: "shimmer", lower: 0.85, upper: 1.15),
            try VarietyRange(name: "driftPace", lower: 0.9, upper: 1.1),
        ]
        let spec: VarietySpec = try VarietySpec(
            scope: "r03-g22", palettes: ["dusk", "aurora", "nebula", "ember", "deepfield"], ranges: ranges)
        let plan: [LevelVariety] = LevelVarietyPlanner.planCurriculum(spec, seed: catalog.seed, bands: 5, perBand: 20)
        try #require(plan.count == 100)
        for index in 0..<100 {
            let entry: Entry = catalog.entries[index]
            #expect(entry.palette == plan[index].paletteID, "\(entry.level.id)")
            #expect(entry.variety == plan[index].values, "\(entry.level.id)")
        }
    }

    // MARK: Digest and determinism (T-R03G2203-021; SC-R03G2203-004)

    /// Prints the digest and compares it with the pin once the pin is not "RECORD" (never `checkPin`, which would
    /// fail the two RECORD runs).
    @Test func digestIsPrintedAndCompared() throws {
        let digest: String = try Self.catalog().digest
        print("PROBE curriculum-digest \(digest)")
        print("PROBE curriculum-model-digest \(digest == Self.modelDigest ? "equal" : "differ")")
        #expect(digest.count == 64)
        if Self.pinnedDigest != "RECORD" { #expect(digest == Self.pinnedDigest) }
    }

    @Test func digestIsRebuiltFromTheLines() throws {
        let catalog: Curriculum = try Self.catalog()
        var text: String = "moire-observatory\n"
        for entry in catalog.entries {
            let line: String = entry.level.fingerprint + " " + String(entry.moveCount) + " " + entry.target.line
            #expect(Curriculum.digestLine(entry) == line)
            text += line + "\n"
        }
        #expect(catalog.digest == StableHash.sha256Hex(Array(text.utf8)))
    }

    /// Loads the resource once, on its own clock, and asserts the entry count alone.
    @Test func loadTimeIsPrinted() throws {
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let catalog: Curriculum = try Curriculum.load()
        let elapsed: String = Self.seconds(clock.now - started)
        print("PROBE load seconds \(elapsed) entries \(catalog.entries.count)")
        #expect(catalog.entries.count == 100)
    }

    @Test func storedBytesAreCanonical() throws {
        let catalog: Curriculum = try Self.catalog()
        let stored: Data = try Curriculum.resourceBytes()
        print("PROBE resource-bytes \(stored.count)")
        #expect(catalog.encoded() == stored)
        let decoded: Curriculum = try Curriculum.decode(stored)
        #expect(decoded == catalog)
        #expect(decoded.encoded() == stored)
        let text: String = String(decoding: stored, as: UTF8.self)
        #expect(text.hasPrefix("{\"digest\":\"" + catalog.digest + "\",\"entries\":["))
        #expect(text.hasSuffix(",\"schema\":1,\"seed\":\"00002882fa558351\"}\n"))
        #expect(stored.filter { (byte: UInt8) -> Bool in byte == 0x0A }.count == 1)
        #expect(!stored.contains(0x0D))
    }

    @Test func varietyIsOutsideTheDigest() throws {
        let catalog: Curriculum = try Self.catalog()
        var entries: [Entry] = catalog.entries
        let first: Entry = entries[0]
        entries[0] = Entry(index: first.index, band: first.band, world: first.world, tier: first.tier,
                           slot: first.slot, attempt: first.attempt, authored: first.authored, level: first.level,
                           target: first.target, moves: first.moves, moveCount: first.moveCount,
                           solutionCount: first.solutionCount, work: first.work, repairs: first.repairs,
                           contrast: first.contrast, idea: first.idea, note: first.note, palette: "other",
                           variety: ["fringeGlow": 1])
        let changed: Curriculum = Curriculum(id: catalog.id, seed: catalog.seed, entries: entries,
                                             rejections: catalog.rejections)
        #expect(changed != catalog)
        #expect(changed.encoded() != catalog.encoded())
        #expect(changed.digest == catalog.digest)
    }

    @Test func firstBandCompilesTwiceToTheSameBytes() throws {
        let first: [Entry] = try Compiler.compileBand(Manifest.standard, band: 0)
        let second: [Entry] = try Compiler.compileBand(Manifest.standard, band: 0)
        #expect(first.count == 20)
        #expect(Self.bytes(first) == Self.bytes(second))
        #expect(Self.bytes(first) == Self.bytes(Array(try Self.catalog().entries.prefix(20))))
    }

    /// The seed + 1 fixture (contracts/compiler.md §Fixtures): slot 2 of band 1 with an empty seen set, and the first
    /// recipe refused.
    @Test func anotherSeedGivesAnotherLevel() throws {
        let standard: Manifest = Manifest.standard
        let other: Manifest = try Manifest(id: standard.id, seed: standard.seed + 1, shapes: standard.shapes,
                                           authored: standard.authored)
        let plain: Entry = try Compiler.compileSlot(standard, band: 0, slot: 2, seen: [])
        #expect(plain.attempt == 0)
        #expect(try Self.plainFingerprint(plain.level)
                == "5e06b152cc2ea6fe6360104d929873da9eed7eca686854bcdfd11abbaa84c02f")
        let changed: Entry = try Compiler.compileSlot(other, band: 0, slot: 2, seen: [])
        #expect(changed.attempt == 1)
        #expect(changed.moveCount == 1)
        #expect(try Self.plainFingerprint(changed.level)
                == "86c144c1404ac43a11ef612c67a3c45f8c4783d395d9bb552fb62a792535de5b")
        let whole: Failure? = Self.refusal { () throws(Failure) in _ = try Compiler.compile(other) }
        #expect(whole == .recipe(index: 0, reason: "strays"), "\(String(describing: whole))")
    }

    // MARK: Proofs (T-R03G2203-025; SC-R03G2203-001 … 003)

    /// Each level of the range: the solver finds one solution, the stored target, moves, work and contrast; its
    /// certificate proves 1; both witnesses verify; the compiler's enumeration finds the same one setting.
    @Test(arguments: MoireObservatoryCurriculumTests.proofRanges)
    func rangeIsUniqueAndProven(range: ProofRange) throws {
        let clock: ContinuousClock = ContinuousClock()
        let started: ContinuousClock.Instant = clock.now
        let entries: [Entry] = try Self.catalog().entries
        for slot in range.slots {
            let entry: Entry = entries[20 * range.band + slot]
            let level: Level = entry.level
            let id: String = level.id
            guard case .solved(let found) = try MoireObservatorySolver.solve(level) else {
                Issue.record("\(id) does not solve from its start")
                continue
            }
            #expect(found.solutionCount == 1, "\(id): solutions")
            #expect(found.target == entry.target, "\(id): target")
            #expect(found.moves == entry.moves, "\(id): moves")
            #expect(found.contrast == entry.contrast, "\(id): contrast")
            #expect(found.work == entry.work, "\(id): work")
            #expect(entry.work <= Self.modelMostWork, "\(id): work \(entry.work)")
            let certificate: ProductRefutation = try #require(found.certificate, "\(id) has no certificate")
            #expect(try MoireObservatoryReplay.verifyCertificate(level, certificate) == 1, "\(id): certificate")
            #expect(MoireObservatoryReplay.verify(level, witness: found), "\(id): the solver's witness")
            #expect(MoireObservatoryReplay.verify(level, witness: Self.witness(entry)), "\(id): the stored witness")
            #expect(Compiler.revealing(level) == [entry.target], "\(id): revealing settings")
        }
        let elapsed: String = Self.seconds(clock.now - started)
        print("PROBE oracle-seconds \(range.testDescription) proof \(elapsed) oracle -")
    }

    @Test func proofRangesCoverTheCatalogOnce() {
        var times: [Int] = Array(repeating: 0, count: 100)
        for range in Self.proofRanges {
            for slot in range.slots { times[20 * range.band + slot] += 1 }
        }
        #expect(times == Array(repeating: 1, count: 100))
    }

    /// 100 distinct geometry keys and "mo-key" fingerprints, and `seenKeys(of:)` gives exactly these two.
    @Test func storedKeysAreDistinct() throws {
        var keys: Set<String> = []
        var plain: Set<String> = []
        for entry in try Self.catalog().entries {
            let key: String = Compiler.geometryKey(entry.level)
            let fingerprint: String = try Self.plainFingerprint(entry.level)
            #expect(Set(Compiler.seenKeys(of: entry)) == [key, fingerprint], "\(entry.level.id)")
            keys.insert(key)
            plain.insert(fingerprint)
        }
        #expect(keys.count == 100)
        #expect(plain.count == 100)
    }

    // MARK: Teaching (T-R03G2203-029; SC-R03G2203-005)

    @Test func authoredLevelsOpenEachBand() throws {
        let entries: [Entry] = try Self.catalog().entries
        for index in 0..<10 {
            let band: Int = index / 2
            let row: AuthoredRow = Self.authoredRows[index]
            let entry: Entry = entries[20 * band + index % 2]
            let id: String = entry.level.id
            #expect(entry.authored, "\(id)")
            #expect(entry.idea == row.idea, "\(id): idea")
            #expect(entry.note == row.note, "\(id): note")
            #expect(entry.slot == index % 2, "\(id): slot")
            #expect(entry.attempt == row.search, "\(id): search index")
            #expect(entry.moveCount == row.moves, "\(id): moves")
            #expect(entry.level.width == row.width && entry.level.height == row.height, "\(id): sky")
            let used: Set<Idea> = Self.plainIdeas(entry)
            #expect(used.contains(row.idea), "\(id) does not use its idea")
            if index % 2 == 0 {
                #expect(!used.contains(Self.authoredRows[index + 1].idea), "\(id) uses the band's second idea")
            }
        }
        for entry in entries where entry.index % 20 >= 2 {
            #expect(!entry.authored && entry.idea == nil && entry.note == nil, "\(entry.level.id)")
        }
    }

    /// `ideas` equals the table of spec §Ideas on every level; no level uses an idea of a later band; the use counts
    /// are the model's.
    @Test func ideasAreTaughtBeforeUse() throws {
        #expect(Idea.allCases.count == 10)
        for idea in Idea.allCases { #expect(idea.band == Self.introduction[idea], "\(idea)") }
        var counts: [Idea: Int] = [:]
        for entry in try Self.catalog().entries {
            let used: Set<Idea> = Self.plainIdeas(entry)
            #expect(Compiler.ideas(entry.level, witness: entry.moves) == used, "\(entry.level.id)")
            for idea in used {
                counts[idea, default: 0] += 1
                #expect(Self.introduction[idea, default: 5] <= entry.band, "\(entry.level.id) uses \(idea) early")
            }
        }
        #expect(counts == Self.ideaUse)
    }
}
