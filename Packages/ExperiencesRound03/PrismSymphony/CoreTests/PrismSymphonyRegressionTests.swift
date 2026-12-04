// PrismSymphonyRegressionTests — feature R03-G03-09 T-R03G0309-010 (agent F) (FR-R03G0309-001 … 003;
// SC-R03G0309-001, 002; research D2, D3; analysis amendments A2, A3; contract
// specs/r03-g03-09-unit-integration-simulator-and-shad/contracts/regression.md). Written before
// `PrismSymphonyRegression.swift`. The shipped catalog (`PrismCurriculum.load()`, decoded once per process) gives no
// failure, checked in 5 band tests of 20 levels; all 100 witnesses, played as one `set` per changed prism then a
// commit on a fresh `PrismSymphonyPlay`, solve in exactly their fewest sets; each of the five alteration kinds of
// research D2 on an in-memory copy gives exactly its named failures and no other level fails: level geometry (ps-041
// without its one listed neighbour pair: 3 solving settings, a 3-set, 3-turn target → fewest, target, turns,
// unique), budget (counterexample 2: ps-037 8 → 2 → budget, witness), witness target (ps-037 prism 0 index 3 → 4 →
// target, witness), junction chord (ps-037 junction 0 diminished → major: no setting solves → fewest, witness) and
// curriculum digest (the catalog id changed → `level catalog digest`); the regression pin equals the R03-G03-03
// curriculum pin. The expected sets were derived from an exhaustive model of the judge over each altered level (at
// most 125 settings). Cost: each alteration test checks the whole catalog (100 replays and 100 solves within the
// solver's default budget; the shipped levels hold at most 22,500 settings). Explicit types, plain loops; no clock,
// no random source.
//
// R03-G04-09 T-R03G0409-008 (agent E) (research D9, lift L3): the expected failures come from the shared
// `RegressionExpect.expected` and each shipped band is checked through `RegressionExpect.band` (Prism prints no band
// probe); the witness test keeps its own replay loop as an oracle independent of the checker's shared replay.
import Testing
import VisualCoreExperience
import VisualCoreMath
import VisualCoreSimulation
import VisualCoreTestSupport
@testable import PrismSymphonyCore

@Suite struct PrismSymphonyRegressionTests {
    typealias Curriculum = PrismCurriculum
    typealias Entry = PrismCurriculumEntry
    typealias Level = PrismSymphonyLevel

    /// The stored catalog, decoded once per process.
    static let loaded: Result<Curriculum, PrismCurriculumError> = Result { () throws(PrismCurriculumError) in
        try Curriculum.load()
    }

    /// The stored catalog, or the decode error.
    static func catalog() throws -> Curriculum {
        try loaded.get()
    }

    /// `catalog` with the entry at `index` replaced by `entry` (id, seed and rejections kept).
    static func replacing(_ catalog: Curriculum, at index: Int, with entry: Entry) -> Curriculum {
        var entries: [Entry] = catalog.entries
        entries[index] = entry
        return Curriculum(id: catalog.id, seed: catalog.seed, entries: entries, rejections: catalog.rejections)
    }

    /// `entry` with its level and target replaced (every other stored value kept).
    static func altered(_ entry: Entry, level: Level? = nil, target: PrismSettings? = nil) -> Entry {
        Entry(index: entry.index, band: entry.band, level: level ?? entry.level, target: target ?? entry.target,
              turns: entry.turns, turnCount: entry.turnCount, fewestSets: entry.fewestSets,
              solvingSettings: entry.solvingSettings, contrast: entry.contrast, idea: entry.idea, note: entry.note,
              palette: entry.palette, variety: entry.variety)
    }

    /// `level` rebuilt (and checked again) with the given junctions, neighbours or budget.
    static func rebuilt(_ level: Level, junctions: [ChordJunction]? = nil, neighbours: [NeighbourPair]? = nil,
                        budget: Int? = nil) throws -> Level {
        try Level(id: level.id, prisms: level.prisms, voices: level.voices, junctions: junctions ?? level.junctions,
                  neighbours: neighbours ?? level.neighbours, budget: budget ?? level.budget,
                  certifiedImpossible: level.certifiedImpossible)
    }

    /// The failures of `catalog` with `entry` at `index`, checked against the altered copy's own digest.
    static func failures(_ catalog: Curriculum, at index: Int, with entry: Entry) -> [RegressionFailure] {
        let copy: Curriculum = replacing(catalog, at: index, with: entry)
        return PrismRegression.check(catalog: copy, digest: copy.digest)
    }

    // MARK: Pins and names

    @Test func pinEqualsTheCurriculumPin() throws {
        #expect(PrismRegression.pinnedCurriculumDigest == PrismSymphonyCurriculumTests.pinnedDigest)
        #expect(PrismRegression.pinnedCurriculumDigest.count == 64)
        #expect(try Self.catalog().digest == PrismRegression.pinnedCurriculumDigest)
    }

    @Test func partNamesAndCatalogItem() {
        #expect(PrismRegression.parts == ["witness", "budget", "fewest", "turns", "unique", "target", "digest"])
        #expect(PrismRegression.catalogItem == "catalog")
        #expect(RegressionFailure(level: "ps-037", part: "budget").text == "level ps-037 budget")
    }

    // MARK: Shipped catalog (SC-001)

    /// Each band of 20 levels gives no failure; ids follow the 0-based index (amendment A2).
    @Test(arguments: 0..<5) func shippedBandPasses(band: Int) throws {
        let catalog: Curriculum = try Self.catalog()
        try #require(catalog.entries.count == 100)
        for index in (band * 20)..<(band * 20 + 20) {
            #expect(catalog.entries[index].index == index)
        }
        let checked: RegressionBand = RegressionExpect.band(
            entries: catalog.entries, band: band, index: { (entry: Entry) -> Int in entry.index }, printsProbe: false,
            check: { (entry: Entry) -> [RegressionFailure] in
                #expect(entry.band == band)
                #expect(entry.level.id == PrismProgress.id(of: entry.index + 1))
                let failures: [RegressionFailure] = PrismRegression.check(entry: entry)
                #expect(failures.isEmpty, "\(entry.level.id): \(failures.map(\.text))")
                return failures
            })
        #expect(checked.levels == 20)
    }

    /// Every witness solves on a fresh play in exactly its fewest sets (one `set` per changed prism, then commit).
    @Test func everyWitnessSolvesInItsFewestSets() throws {
        let catalog: Curriculum = try Self.catalog()
        var solvedCount: Int = 0
        for entry in catalog.entries {
            let start: PrismSettings = entry.level.startSettings
            try #require(entry.target.indices.count == start.indices.count, "\(entry.level.id)")
            var play: PrismSymphonyPlay = PrismSymphonyPlay(level: entry.level)
            var tick: Int = 0
            var refused: Bool = false
            for prism in 0..<start.indices.count where entry.target.indices[prism] != start.indices[prism] {
                let action: PrismSymphonyAction = .set(prism: prism, index: entry.target.indices[prism], tick: tick)
                if case .failure = play.apply(action) { refused = true }
                tick += 1
            }
            if case .failure = play.apply(.commit(tick: tick)) { refused = true }
            #expect(!refused, "\(entry.level.id)")
            #expect(tick == entry.fewestSets, "\(entry.level.id)")
            if !refused && play.state.status == .solved && play.state.movesSpent == entry.fewestSets
                && play.state.settings == entry.target {
                solvedCount += 1
            }
            #expect(PrismRegression.replay(entry) == entry.target, "\(entry.level.id)")
        }
        #expect(solvedCount == 100)
    }

    // MARK: Alterations (research D2)

    /// Level geometry: ps-041 without its one listed neighbour pair has 3 solving settings and a nearer target.
    @Test func removedNeighbourPairIsCaught() throws {
        let catalog: Curriculum = try Self.catalog()
        let entry: Entry = catalog.entries[40]
        try #require(entry.level.id == "ps-041")
        try #require(entry.level.neighbours.count == 1)
        let level: Level = try Self.rebuilt(entry.level, neighbours: [])
        let failures: [RegressionFailure] = Self.failures(catalog, at: 40, with: Self.altered(entry, level: level))
        #expect(failures == RegressionExpect.expected(level: "ps-041", parts: ["fewest", "target", "turns", "unique"]),
                "\(failures.map(\.text))")
    }

    /// Budget (counterexample 2): ps-037's budget 8 → 2 is below its 3 fewest sets; the third set is refused.
    @Test func budgetBelowFewestSetsIsCaught() throws {
        let catalog: Curriculum = try Self.catalog()
        let entry: Entry = catalog.entries[36]
        try #require(entry.level.id == "ps-037")
        try #require(entry.level.budget == 8)
        try #require(entry.fewestSets == 3)
        let level: Level = try Self.rebuilt(entry.level, budget: 2)
        let failures: [RegressionFailure] = Self.failures(catalog, at: 36, with: Self.altered(entry, level: level))
        #expect(failures == RegressionExpect.expected(level: "ps-037", parts: ["budget", "witness"]),
                "\(failures.map(\.text))")
        #expect(failures.map(\.text).contains("level ps-037 budget"))
    }

    /// Witness target: ps-037's stored index of prism 0 changed 3 → 4 (still 3 sets) no longer solves.
    @Test func changedWitnessTargetIsCaught() throws {
        let catalog: Curriculum = try Self.catalog()
        let entry: Entry = catalog.entries[36]
        try #require(entry.target.indices == [3, 3, 2, 0, 0])
        var indices: [Int] = entry.target.indices
        indices[0] = 4
        let changed: Entry = Self.altered(entry, target: PrismSettings(indices: indices))
        let failures: [RegressionFailure] = Self.failures(catalog, at: 36, with: changed)
        #expect(failures == RegressionExpect.expected(level: "ps-037", parts: ["target", "witness"]),
                "\(failures.map(\.text))")
    }

    /// Junction chord: ps-037's junction 0 diminished → major; no setting solves, so the re-solve fails closed.
    @Test func changedJunctionChordIsCaught() throws {
        let catalog: Curriculum = try Self.catalog()
        let entry: Entry = catalog.entries[36]
        var junctions: [ChordJunction] = entry.level.junctions
        try #require(junctions.count == 2)
        try #require(junctions[0].kind == .diminished)
        junctions[0] = ChordJunction(at: junctions[0].at, kind: .major, root: junctions[0].root)
        let level: Level = try Self.rebuilt(entry.level, junctions: junctions)
        let failures: [RegressionFailure] = Self.failures(catalog, at: 36, with: Self.altered(entry, level: level))
        #expect(failures == RegressionExpect.expected(level: "ps-037", parts: ["fewest", "witness"]),
                "\(failures.map(\.text))")
    }

    /// Curriculum digest: a copy with another catalog id checked against the pin fails only as `level catalog digest`.
    @Test func changedCurriculumDigestIsCaught() throws {
        let catalog: Curriculum = try Self.catalog()
        let copy: Curriculum = Curriculum(id: catalog.id + "-altered", seed: catalog.seed, entries: catalog.entries,
                                          rejections: catalog.rejections)
        #expect(copy.digest != PrismRegression.pinnedCurriculumDigest)
        let failures: [RegressionFailure] = PrismRegression.check(catalog: copy,
                                                                  digest: PrismRegression.pinnedCurriculumDigest)
        #expect(failures == [RegressionFailure(level: "catalog", part: "digest")], "\(failures.map(\.text))")
        #expect(failures.map(\.text) == ["level catalog digest"])
    }
}
