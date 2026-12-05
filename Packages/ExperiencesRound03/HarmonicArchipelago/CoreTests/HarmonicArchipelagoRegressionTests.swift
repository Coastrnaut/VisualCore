// HarmonicArchipelagoRegressionTests — feature R03-G04-09 T-R03G0409-012 (agent H) (FR-R03G0409-001 … 003;
// SC-R03G0409-001, 002; counterexample 2; research D3; analysis amendment A3; data-model.md §RegressionFailure;
// contracts/regression.md). Written before the code it proves.
// - The shipped catalog gives 0 failures, checked per band of 20 levels through the shared `RegressionExpect.band` so
//   each case stays under 10 s (`PROBE regression band=<b> levels=20 failures=<f>`); the pin equals the R03-G04-03
//   curriculum test's pin and the catalog's digest.
// - 100 of 100 stored witnesses, played through `HarmonicArchipelagoPlay` as a player would (the stored ±1 tunes as
//   `tuneMode` / `tunePhase` at ticks 0, 1, 2, …, then `commit`), solve in exactly their `tuneCount` tunes, within
//   the budget, ending on the stored target.
// - The five catalog alteration kinds (level geometry, budget, witness target, witness tunes, curriculum digest) are
//   applied to an in-memory copy of two levels (the altered one and an untouched neighbour) checked against its own
//   digest, so the altered level is named and no other level fails; the digest kind is the same untouched pair given
//   a digest with its last hex digit changed: exactly `level catalog digest`.
// - Level geometry (A3): a fixed list of alterations on band-1 levels in index order (remove one stepping stone, then
//   one storm volume, then move one stone 400,000 grid units aside); the first whose failures are non-empty is used
//   and printed as `PROBE geometry-alteration <level> <kind>`, so the choice is pinned by the run, not guessed.
// - Counterexample 2: ha-037's budget lowered from 7 below its tune count 4 (to 3) gives `level ha-037 budget`; the
//   play then refuses the fourth tune (budget exhausted), so `witness` is named with it, and nothing else.
// Why each alteration must fail: a removed stone frees a constraint, so a second solving setting or a shorter one
// appears (`unique`, `fewest`, `tunes` or `target`); a target one step off differs from both the replay's final
// setting and the solver's unique target (`target` alone, the replay itself still solves); a stored tune reversed
// differs from the solver's tune list (`tunes`; the replay may also miss, `witness` or `target`).
// Explicit types, plain loops; no clock, no random source.
// R03-G05-09 T-R03G0509-007 (agent J): on the shared lift M4 (`RegressionKeys` of VisualCoreTestSupport): the
// two-level copy is `RegressionExpect.pair(_:_:shipped:)`, the parts named for one level `RegressionExpect.parts`,
// and the curriculum-digest alteration `RegressionExpect.digestAlterationProblems` (the curriculum conforms to
// `RegressionCurriculum` below, without @retroactive). Every PROBE line and every failure text is unchanged.
import Testing
import VisualCoreExperience
import VisualCoreMath
import VisualCoreTestSupport
@testable import HarmonicArchipelagoCore

@Suite struct HarmonicArchipelagoRegressionTests {
    typealias Curriculum = ArchipelagoCurriculum
    typealias Entry = ArchipelagoCurriculumEntry
    typealias Level = HarmonicArchipelagoLevel
    typealias Move = HarmonicArchipelagoPuzzle.Move

    /// The level count of the shipped catalog.
    static let levelCount: Int = 100
    /// The grid units a geometry alteration moves a stone along x (within ±1,000,000).
    static let stoneShift: Int = 400_000
    /// The levels the geometry search walks (band 1, index order), so the search stays bounded.
    static let geometryLevels: Int = 20

    // MARK: Shared values

    /// The bundled catalog, loaded once per process.
    static let loaded: Result<Curriculum, ArchipelagoCurriculumError> = loadCatalog()

    /// Loads the bundled catalog.
    static func loadCatalog() -> Result<Curriculum, ArchipelagoCurriculumError> {
        do throws(ArchipelagoCurriculumError) {
            return .success(try Curriculum.load())
        } catch {
            return .failure(error)
        }
    }

    /// The bundled catalog.
    static func catalog() throws -> Curriculum {
        try loaded.get()
    }

    // MARK: Helpers

    /// The catalog entry `id`.
    static func entry(_ id: String) throws -> Entry {
        for entry in try catalog().entries where entry.level.id == id { return entry }
        throw ArchipelagoCurriculumError.resource
    }

    /// `base` with `level`, `target` and `tunes` replaced (tuneCount = tunes.count); every other field kept.
    static func entry(_ base: Entry, level: Level, target: ArchipelagoSettings, tunes: [Move]) -> Entry {
        Entry(index: base.index, band: base.band, level: level, target: target, tunes: tunes, tuneCount: tunes.count,
              fewestMoves: base.fewestMoves, solvingSettings: base.solvingSettings, contrast: base.contrast,
              idea: base.idea, note: base.note, palette: base.palette, variety: base.variety)
    }

    /// `base` rebuilt through the checked initializer with `stones`, `volumes` and `budget` replaced.
    static func level(_ base: Level, stones: [ArchipelagoStone], volumes: [ArchipelagoVolume],
                      budget: Int) throws -> Level {
        try Level(id: base.id, islands: base.islands, bridges: base.bridges, stones: stones, volumes: volumes,
                  clearance: base.clearance, drift: base.drift, budget: budget,
                  certifiedImpossible: base.certifiedImpossible)
    }

    /// An in-memory copy of the shipped catalog holding `altered` then `untouched` (id, seed, rejections kept):
    /// the shared `RegressionExpect.pair`.
    static func pair(_ altered: Entry, _ untouched: Entry) throws -> Curriculum {
        let shipped: Curriculum = try catalog()
        return RegressionExpect.pair(altered, untouched, shipped: shipped)
    }

    /// The untouched neighbour of `entry`: the next catalog entry (the previous one for the last).
    static func neighbour(_ entry: Entry) throws -> Entry {
        let entries: [Entry] = try catalog().entries
        return entries[entry.index + 1 < entries.count ? entry.index + 1 : entry.index - 1]
    }

    /// The failures of `altered` checked in a two-level copy with its untouched neighbour, against the copy's own
    /// digest (so only the per-level parts are judged).
    static func pairFailures(_ altered: Entry) throws -> [RegressionFailure] {
        let copy: Curriculum = try pair(altered, try neighbour(altered))
        return ArchipelagoRegression.check(catalog: copy, digest: copy.digest)
    }

    /// The parts named for level `id` in `failures`, in order (the shared `RegressionExpect.parts`).
    static func parts(_ failures: [RegressionFailure], level id: String) -> [String] {
        RegressionExpect.parts(failures, level: id)
    }

    /// Checks the shape every failure list must have: sorted, each text "level <level> <part>", parts known.
    static func expectWellFormed(_ failures: [RegressionFailure]) {
        let problems: [String] = RegressionExpect.wellFormed(failures, parts: ArchipelagoRegression.parts)
        #expect(problems.isEmpty, "problems: \(problems)")
    }

    /// `stones` without stone `removed`, the later orders of its bridge moved down by one (orders stay 0 … n − 1).
    static func without(_ stones: [ArchipelagoStone], removed: Int) -> [ArchipelagoStone] {
        let gone: ArchipelagoStone = stones[removed]
        var result: [ArchipelagoStone] = []
        for index in 0..<stones.count where index != removed {
            let stone: ArchipelagoStone = stones[index]
            let order: Int = stone.bridge == gone.bridge && stone.order > gone.order ? stone.order - 1 : stone.order
            result.append(ArchipelagoStone(bridge: stone.bridge, order: order, centre: stone.centre,
                                           radius: stone.radius))
        }
        return result
    }

    /// `stones` with stone `moved` shifted ``stoneShift`` grid units along x (back when that would leave the range).
    static func shifted(_ stones: [ArchipelagoStone], moved: Int) -> [ArchipelagoStone] {
        var result: [ArchipelagoStone] = stones
        let stone: ArchipelagoStone = stones[moved]
        let x: Int = stone.centre.x <= 600_000 ? stone.centre.x + stoneShift : stone.centre.x - stoneShift
        result[moved] = ArchipelagoStone(bridge: stone.bridge, order: stone.order,
                                         centre: GridPoint(x: x, y: stone.centre.y, z: stone.centre.z),
                                         radius: stone.radius)
        return result
    }

    /// The geometry alterations of `base` in A3's fixed order: each stone removed, each storm volume removed, each
    /// stone moved; with a kind name. An alteration the level's checks refuse is left out.
    static func geometryAlterations(_ base: Level) -> [(kind: String, level: Level)] {
        var result: [(kind: String, level: Level)] = []
        for index in 0..<base.stones.count {
            let stones: [ArchipelagoStone] = without(base.stones, removed: index)
            if let level = try? Self.level(base, stones: stones, volumes: base.volumes, budget: base.budget) {
                result.append((kind: "remove-stone-\(index)", level: level))
            }
        }
        for index in 0..<base.volumes.count {
            var volumes: [ArchipelagoVolume] = base.volumes
            volumes.remove(at: index)
            if let level = try? Self.level(base, stones: base.stones, volumes: volumes, budget: base.budget) {
                result.append((kind: "remove-volume-\(index)", level: level))
            }
        }
        for index in 0..<base.stones.count {
            let stones: [ArchipelagoStone] = shifted(base.stones, moved: index)
            if let level = try? Self.level(base, stones: stones, volumes: base.volumes, budget: base.budget) {
                result.append((kind: "move-stone-\(index)", level: level))
            }
        }
        return result
    }

    /// `settings` with `island`'s phase step (or, with `phase` false, its mode index) moved one place up, wrapping.
    static func bumped(_ settings: ArchipelagoSettings, island: Int, phase: Bool, count: Int) -> ArchipelagoSettings {
        var modes: [Int] = settings.modes
        var steps: [Int] = settings.steps
        if phase {
            steps[island] = (steps[island] + 1) % count
        } else {
            modes[island] = (modes[island] + 1) % count
        }
        return ArchipelagoSettings(modes: modes, steps: steps)
    }

    // MARK: Shipped catalog (SC-001)

    /// The five bands of 20 levels; each band is its own test case so each stays under 10 s.
    static let bands: [Int] = [0, 1, 2, 3, 4]

    @Test(arguments: bands) func shippedBandHasNoFailures(band: Int) throws {
        let catalog: Curriculum = try Self.catalog()
        #expect(catalog.entries.count == Self.levelCount)
        let checked: RegressionBand = RegressionExpect.band(
            entries: catalog.entries, band: band, size: 20,
            index: { (entry: Entry) -> Int in entry.index }, printsProbe: true,
            check: { (entry: Entry) -> [RegressionFailure] in ArchipelagoRegression.check(entry: entry) })
        #expect(checked.levels == 20)
        #expect(checked.failures.isEmpty, "failures: \(RegressionExpect.texts(checked.failures))")
    }

    @Test func shippedCatalogDigestIsPinned() throws {
        let catalog: Curriculum = try Self.catalog()
        #expect(catalog.digest == ArchipelagoRegression.pinnedCurriculumDigest)
    }

    @Test func pinnedDigestAgreesWithCurriculumPinAndCatalog() throws {
        // The R03-G04-03 pin lives in HarmonicArchipelagoCurriculumTests.
        let catalog: Curriculum = try Self.catalog()
        #expect(ArchipelagoRegression.pinnedCurriculumDigest.count == 64)
        #expect(ArchipelagoRegression.pinnedCurriculumDigest == HarmonicArchipelagoCurriculumTests.pinnedDigest)
        #expect(ArchipelagoRegression.pinnedCurriculumDigest == catalog.digest)
    }

    @Test func partsAndCatalogItemAreTheContractNames() {
        #expect(ArchipelagoRegression.parts == ["witness", "budget", "fewest", "tunes", "unique", "target", "digest"])
        #expect(ArchipelagoRegression.catalogItem == "catalog")
        #expect(ArchipelagoRegression.catalogItem == RegressionCheck.catalogItem)
    }

    @Test func everyWitnessSolvesThroughThePlayInExactlyItsTunes() throws {
        let catalog: Curriculum = try Self.catalog()
        var solved: Int = 0
        for entry in catalog.entries {
            let id: String = entry.level.id
            #expect(entry.tuneCount == entry.tunes.count, "\(id): tuneCount equals the tunes")
            #expect(entry.tuneCount <= entry.level.budget, "\(id): tunes within the budget")
            var play: HarmonicArchipelagoPlay = HarmonicArchipelagoPlay(level: entry.level)
            var tick: Int = 0
            var refused: Bool = false
            for move in entry.tunes {
                let action: HarmonicArchipelagoAction = move.phase
                    ? .tunePhase(island: move.island, by: move.by, tick: tick)
                    : .tuneMode(island: move.island, by: move.by, tick: tick)
                if case .failure = play.apply(action) { refused = true }
                tick += 1
            }
            if case .failure = play.apply(.commit(tick: tick)) { refused = true }
            let solves: Bool = !refused && play.state.status == .solved
                && play.state.movesSpent == entry.tuneCount && play.state.settings == entry.target
            #expect(solves, "\(id): the witness solves in exactly \(entry.tuneCount) tunes on the target")
            #expect(ArchipelagoRegression.replay(entry) == entry.target, "\(id): the checker's replay agrees")
            if solves { solved += 1 }
        }
        #expect(solved == Self.levelCount)
    }

    // MARK: Catalog alterations (FR-003, SC-002)

    @Test func untouchedPairHasNoFailures() throws {
        let copy: Curriculum = try Self.pair(try Self.entry("ha-001"), try Self.entry("ha-002"))
        let failures: [RegressionFailure] = ArchipelagoRegression.check(catalog: copy, digest: copy.digest)
        #expect(failures.isEmpty, "failures: \(RegressionExpect.texts(failures))")
    }

    @Test func geometryAlterationIsNamed() throws {
        let allowed: Set<String> = ["witness", "fewest", "tunes", "unique", "target"]
        let entries: [Entry] = try Self.catalog().entries
        var chosen: (id: String, kind: String, failures: [RegressionFailure])? = nil
        for base in entries where base.index < Self.geometryLevels && chosen == nil {
            for alteration in Self.geometryAlterations(base.level) where chosen == nil {
                let altered: Entry = Self.entry(base, level: alteration.level, target: base.target,
                                                tunes: base.tunes)
                let failures: [RegressionFailure] = try Self.pairFailures(altered)
                if !failures.isEmpty { chosen = (id: base.level.id, kind: alteration.kind, failures: failures) }
            }
        }
        guard let chosen else {
            Issue.record("no geometry alteration of the first \(Self.geometryLevels) levels was detected")
            return
        }
        print("PROBE geometry-alteration \(chosen.id) \(chosen.kind)")
        Self.expectWellFormed(chosen.failures)
        let named: [String] = Self.parts(chosen.failures, level: chosen.id)
        let texts: [String] = RegressionExpect.texts(chosen.failures)
        #expect(chosen.failures.count == named.count, "only \(chosen.id) fails: \(texts)")
        for part in named {
            #expect(allowed.contains(part), "\(chosen.id) \(chosen.kind): unexpected part \(part)")
        }
    }

    @Test func budgetAlterationIsNamed() throws {
        let base: Entry = try Self.entry("ha-001")
        #expect(base.tuneCount >= 2)
        let level: Level = try Self.level(base.level, stones: base.level.stones, volumes: base.level.volumes,
                                          budget: base.tuneCount - 1)
        let altered: Entry = Self.entry(base, level: level, target: base.target, tunes: base.tunes)
        let failures: [RegressionFailure] = try Self.pairFailures(altered)
        Self.expectWellFormed(failures)
        // The budget below the tune count also refuses the witness's last tune.
        #expect(failures == RegressionExpect.expected(level: "ha-001", parts: ["budget", "witness"]),
                "failures: \(RegressionExpect.texts(failures))")
    }

    @Test func witnessTargetAlterationIsNamed() throws {
        let base: Entry = try Self.entry("ha-001")
        var target: ArchipelagoSettings? = nil
        for (index, island) in base.level.islands.enumerated() where target == nil {
            if island.steps > 1 {
                target = Self.bumped(base.target, island: index, phase: true, count: island.steps)
            } else if island.modes.count > 1 {
                target = Self.bumped(base.target, island: index, phase: false, count: island.modes.count)
            }
        }
        guard let target else {
            Issue.record("ha-001 has no adjustable island")
            return
        }
        #expect(target != base.target)
        let altered: Entry = Self.entry(base, level: base.level, target: target, tunes: base.tunes)
        let failures: [RegressionFailure] = try Self.pairFailures(altered)
        Self.expectWellFormed(failures)
        #expect(failures == RegressionExpect.expected(level: "ha-001", parts: ["target"]),
                "failures: \(RegressionExpect.texts(failures))")
    }

    @Test func witnessTunesAlterationIsNamed() throws {
        let base: Entry = try Self.entry("ha-001")
        var tunes: [Move] = base.tunes
        #expect(!tunes.isEmpty)
        tunes[0] = Move(island: tunes[0].island, phase: tunes[0].phase, by: -tunes[0].by)
        let altered: Entry = Self.entry(base, level: base.level, target: base.target, tunes: tunes)
        let failures: [RegressionFailure] = try Self.pairFailures(altered)
        Self.expectWellFormed(failures)
        let named: [String] = Self.parts(failures, level: "ha-001")
        #expect(named.contains("tunes"), "failures: \(RegressionExpect.texts(failures))")
        #expect(failures.count == named.count, "only ha-001 fails: \(RegressionExpect.texts(failures))")
        for part in named {
            #expect(["witness", "tunes", "target"].contains(part), "unexpected part \(part)")
        }
    }

    @Test func curriculumDigestAlterationIsNamed() throws {
        let copy: Curriculum = try Self.pair(try Self.entry("ha-001"), try Self.entry("ha-002"))
        let problems: [String] = RegressionExpect.digestAlterationProblems(
            copy, parts: ArchipelagoRegression.parts,
            check: { (catalog: Curriculum, digest: String) -> [RegressionFailure] in
                ArchipelagoRegression.check(catalog: catalog, digest: digest)
            })
        for problem in problems {
            Issue.record(Comment(rawValue: problem))
        }
        #expect(RegressionExpect.digestFailure.text == "level catalog digest")
    }

    // MARK: Counterexample 2

    @Test func ha037BudgetBelowTuneCountIsNamed() throws {
        let base: Entry = try Self.entry("ha-037")
        #expect(base.level.budget == 7)
        #expect(base.tuneCount == 4)
        let level: Level = try Self.level(base.level, stones: base.level.stones, volumes: base.level.volumes,
                                          budget: 3)
        let altered: Entry = Self.entry(base, level: level, target: base.target, tunes: base.tunes)
        let failures: [RegressionFailure] = try Self.pairFailures(altered)
        Self.expectWellFormed(failures)
        #expect(RegressionExpect.texts(failures).contains("level ha-037 budget"),
                "failures: \(RegressionExpect.texts(failures))")
        // The play refuses the fourth tune once three are spent, so the witness is named with the budget.
        #expect(failures == RegressionExpect.expected(level: "ha-037", parts: ["budget", "witness"]),
                "failures: \(RegressionExpect.texts(failures))")
    }
}

/// The shipped curriculum as the shared regression fixtures see it (every requirement is already public).
extension ArchipelagoCurriculum: RegressionCurriculum {}
