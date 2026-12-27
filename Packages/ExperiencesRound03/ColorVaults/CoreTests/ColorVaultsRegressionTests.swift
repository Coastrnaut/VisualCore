// ColorVaultsRegressionTests — feature R03-G16-09 T-R03G1609-013 (agent C) (FR-R03G1609-001 … 003; SC-R03G1609-001,
// 002; research D2; data-model.md §2, §3; contracts/regression.md §1). Written before the code it proves.
// - The shipped catalog gives no failure, one case per band of 20 levels (`PROBE regression band=<b> levels=20
//   failures=<f>`); the pin equals the R03-G16-03 curriculum test's pin and the loaded catalog's digest.
// - The 100 stored witnesses, played through `ColorVaultsPlay` as a player would, solve their vaults in exactly their
//   stored moves, 751 turns in all, and the checker's own replay ends on every stored target.
// - The alterations 1 … 7 and 10 of data-model.md §3 are made on an in-memory copy of two levels (the altered one and
//   its untouched neighbour, the shared `RegressionExpect.pair`) checked against its own digest. Each expects its
//   exact list: these parts, this level, nothing for the neighbour. Rows 8 and 9 (the saves) are in
//   `ColorVaultsGoldenTests`.
// - Two rows have a control: one reversed turn of six is a wrong witness, not only another route; a budget equal to
//   the moves is no failure.
// Every fact an alteration rests on is a `#require`, so a changed catalog cannot turn a test into an accident. The
// altered levels are named here; no test searches for one. Explicit types, plain loops; no clock, no random source.
import Testing
import VisualCoreExperience
import VisualCoreMath
import VisualCoreSimulation
import VisualCoreTestSupport
@testable import ColorVaultsCore

/// The Color Vaults curriculum has the shape of the shared regression catalog.
extension ColorVaultsCurriculum: RegressionCurriculum {}

@Suite struct ColorVaultsRegressionTests {
    typealias Curriculum = ColorVaultsCurriculum
    typealias Entry = VaultCurriculumEntry
    typealias Level = ColorVaultsLevel

    /// The level count of the shipped catalog.
    static let levelCount: Int = 100
    /// The turns of all stored witnesses.
    static let turnCount: Int = 751
    /// The levels per band.
    static let perBand: Int = 20
    /// The five bands; each is a test case of its own.
    static let bands: [Int] = [0, 1, 2, 3, 4]

    // MARK: Helpers

    /// The bundled catalog, decoded once per process.
    static let loaded: Result<Curriculum, VaultCurriculumError> = Result { () throws(VaultCurriculumError) in
        try Curriculum.load()
    }

    /// The bundled catalog.
    static func catalog() throws -> Curriculum {
        try loaded.get()
    }

    /// The catalog entry `id`.
    static func entry(_ id: String) throws -> Entry {
        let entries: [Entry] = try catalog().entries
        return try #require(entries.first { (entry: Entry) -> Bool in entry.level.id == id }, "no entry \(id)")
    }

    /// `base` with the given fields replaced; every other field kept.
    static func altered(_ base: Entry, level: Level? = nil, target: VaultSetting? = nil, turns: [DialTurn]? = nil,
                        moveCount: Int? = nil, dropsContrast: Bool = false) -> Entry {
        Entry(index: base.index, band: base.band, world: base.world, tier: base.tier, slot: base.slot,
              attempt: base.attempt, authored: base.authored, level: level ?? base.level,
              target: target ?? base.target, turns: turns ?? base.turns, moveCount: moveCount ?? base.moveCount,
              solutionCount: base.solutionCount, work: base.work, repairs: base.repairs,
              contrast: dropsContrast ? nil : base.contrast, idea: base.idea, note: base.note, palette: base.palette,
              variety: base.variety)
    }

    /// `base` rebuilt through the checked initializer with `targets` or `budget` replaced.
    static func level(_ base: Level, targets: [Int]? = nil, budget: Int? = nil) throws -> Level {
        try Level(version: base.version, id: base.id, parents: base.parents, source: base.source, shifts: base.shifts,
                  filterStarts: base.filterStarts, filterWidths: base.filterWidths, pinned: base.pinned,
                  targets: targets ?? base.targets, budget: budget ?? base.budget,
                  certifiedImpossible: base.certifiedImpossible)
    }

    /// The in-memory copy of the shipped catalog holding `altered`, then its untouched neighbour: the next entry, the
    /// previous one for the last.
    static func pair(_ altered: Entry) throws -> Curriculum {
        let shipped: Curriculum = try catalog()
        let next: Int = altered.index + 1
        let at: Int = next < shipped.entries.count ? next : altered.index - 1
        let neighbour: Entry = try #require(shipped.entries.indices.contains(at) ? shipped.entries[at] : nil)
        try #require(neighbour.level.id != altered.level.id, "the neighbour is another level")
        return RegressionExpect.pair(altered, neighbour, shipped: shipped)
    }

    /// Expects exactly the failures `parts` of the altered level from the pair's check against its own digest, well
    /// formed, and the same list from the level's own check.
    static func expect(_ parts: [String], of altered: Entry, _ kind: String) throws {
        let copy: Curriculum = try pair(altered)
        let failures: [RegressionFailure] = ColorVaultsRegression.check(catalog: copy, digest: copy.digest)
        let wanted: [String] = RegressionExpect.expectedTexts(level: altered.level.id, parts: parts)
        let texts: [String] = RegressionExpect.texts(failures)
        #expect(texts == wanted, "\(kind): \(texts)")
        let shape: [String] = RegressionExpect.wellFormed(failures, parts: ColorVaultsRegression.parts)
        #expect(shape == [], "\(kind): \(shape)")
        #expect(ColorVaultsRegression.check(entry: altered) == failures, "\(kind): the level's own check agrees")
    }

    /// The turn of gate `gate` in `direction`.
    static func turn(_ gate: Int, _ direction: Int) throws -> DialTurn {
        try #require(DialTurn(control: gate, direction: direction))
    }

    /// `turns` with the first `count` turns of gate 1 reversed.
    static func reversingGateOne(_ turns: [DialTurn], count: Int) throws -> [DialTurn] {
        var result: [DialTurn] = turns
        var left: Int = count
        for index in result.indices where left > 0 && result[index].control == 1 {
            result[index] = try turn(1, -result[index].direction)
            left -= 1
        }
        try #require(left == 0, "fewer than \(count) turns of gate 1")
        return result
    }

    // MARK: The shipped catalog (US1; SC-R03G1609-001)

    @Test(arguments: bands) func everyShippedBandPasses(band: Int) throws {
        let entries: [Entry] = try Self.catalog().entries
        #expect(entries.count == Self.levelCount)
        let checked: RegressionBand = RegressionExpect.band(
            entries: entries, band: band, size: Self.perBand,
            index: { (entry: Entry) -> Int in entry.index }, printsProbe: true,
            check: { (entry: Entry) -> [RegressionFailure] in ColorVaultsRegression.check(entry: entry) })
        #expect(checked.levels == Self.perBand)
        #expect(checked.failures.isEmpty, "failures: \(RegressionExpect.texts(checked.failures))")
    }

    @Test func digestIsPinned() throws {
        let digest: String = try Self.catalog().digest
        #expect(ColorVaultsRegression.pinnedCurriculumDigest == ColorVaultsCurriculumTests.pinnedDigest)
        #expect(ColorVaultsRegression.pinnedCurriculumDigest == digest)
    }

    @Test func partsAndTheCatalogItemHaveTheirNames() {
        #expect(ColorVaultsRegression.parts == ["witness", "budget", "fewest", "moves", "unique", "target", "digest"])
        #expect(ColorVaultsRegression.catalogItem == "catalog")
    }

    @Test func everyWitnessSolvesItsVaultInItsStoredTurns() throws {
        var turns: Int = 0
        var solved: Int = 0
        for entry in try Self.catalog().entries {
            let id: String = entry.level.id
            var play: ColorVaultsPlay = ColorVaultsPlay(level: entry.level)
            var tick: Int = 1
            var refused: Int = 0
            for turn in entry.turns {
                let action: ColorVaultsAction = .turn(gate: "g\(turn.control)", direction: turn.direction, tick: tick)
                if case .failure = play.apply(action) { refused += 1 }
                tick += 1
            }
            if case .failure = play.apply(.commit(tick: tick)) { refused += 1 }
            #expect(refused == 0, "\(id): \(refused) actions refused")
            #expect(play.outcome == .solved, "\(id): \(play.outcome.canonicalText)")
            #expect(play.moves == entry.moveCount && entry.turns.count == entry.moveCount, "\(id): \(play.moves) moves")
            #expect(play.setting == entry.target, "\(id): ends off its target")
            #expect(ColorVaultsRegression.replay(entry) == entry.target, "\(id): the checker's replay differs")
            turns += entry.turns.count
            if play.outcome == .solved { solved += 1 }
        }
        print("PROBE regression witness-replay solved=\(solved)/\(Self.levelCount) turns=\(turns)")
        #expect(solved == Self.levelCount)
        #expect(turns == Self.turnCount)
    }

    // MARK: The alterations (US1; FR-R03G1609-003; SC-R03G1609-002)

    @Test func anUntouchedPairPasses() throws {
        try Self.expect([], of: try Self.entry("cv-001"), "untouched")
        try Self.expect([], of: try Self.entry("cv-100"), "untouched, the last level")
    }

    /// Row 1.
    @Test func aDroppedTurnIsNamed() throws {
        let base: Entry = try Self.entry("cv-001")
        try #require(base.turns.count == 3 && base.moveCount == 3)
        let altered: Entry = Self.altered(base, turns: Array(base.turns.dropLast()))
        #expect(ColorVaultsRegression.replay(altered) == nil, "a turn count other than the stored one is not replayed")
        try Self.expect(["moves", "witness"], of: altered, "dropped turn")
    }

    /// Row 2, with its control.
    @Test func aReversedHalfRingRouteIsNamed() throws {
        for id in ["cv-061", "cv-081", "cv-100"] {
            let base: Entry = try Self.entry(id)
            var gateOne: [Int] = []
            for turn in base.turns where turn.control == 1 { gateOne.append(turn.direction) }
            try #require(gateOne == [1, 1, 1, 1, 1, 1], "\(id): gate 1 goes half a ring by +1")
            let reversed: Entry = Self.altered(base, turns: try Self.reversingGateOne(base.turns, count: 6))
            #expect(ColorVaultsRegression.replay(reversed) == base.target, "\(id): the other way round also solves")
            try Self.expect(["moves"], of: reversed, "\(id) reversed route")
            let one: Entry = Self.altered(base, turns: try Self.reversingGateOne(base.turns, count: 1))
            try Self.expect(["moves", "witness"], of: one, "\(id) with one turn reversed")
        }
    }

    /// Row 3, with its control.
    @Test func aBudgetBelowTheMovesIsNamed() throws {
        let base: Entry = try Self.entry("cv-037")
        try #require(base.level.budget == 9 && base.moveCount == 5 && base.turns.count == 5)
        let short: Entry = Self.altered(base, level: try Self.level(base.level, budget: 4))
        try Self.expect(["budget", "witness"], of: short, "budget 4")
        let exact: Entry = Self.altered(base, level: try Self.level(base.level, budget: 5))
        try Self.expect([], of: exact, "budget 5")
    }

    /// Row 4.
    @Test func aChangedMoveCountIsNamed() throws {
        let base: Entry = try Self.entry("cv-001")
        try #require(base.moveCount == 3)
        try Self.expect(["fewest", "witness"], of: Self.altered(base, moveCount: 4), "move count 4")
    }

    /// Row 5.
    @Test func aSecondSolvingSettingIsNamed() throws {
        let base: Entry = try Self.entry("cv-029")
        try #require(base.level.targets == [-1, -1, 1, 8] && base.solutionCount == 1)
        var targets: [Int] = base.level.targets
        targets[2] = Level.noTarget
        let altered: Entry = Self.altered(base, level: try Self.level(base.level, targets: targets))
        #expect(ColorVaultsRegression.replay(altered) == base.target, "the stored witness still solves")
        let solution: VaultWitness = try #require(ColorVaultsRegression.solved(altered.level))
        #expect(solution.solutionCount == 9)
        #expect(solution.target.shifts == [0, 10, 9, 8])
        try Self.expect(["fewest", "moves", "target", "unique"], of: altered, "second solution")
    }

    /// Row 6.
    @Test func aChangedTargetIsNamed() throws {
        let base: Entry = try Self.entry("cv-001")
        try #require(base.target.shifts == [0, 3])
        let altered: Entry = Self.altered(base, target: VaultSetting(shifts: [0, 4]))
        try Self.expect(["target", "witness"], of: altered, "changed target")
    }

    /// Row 7.
    @Test func aChangedCatalogDigestIsNamed() throws {
        let copy: Curriculum = try Self.pair(try Self.entry("cv-001"))
        let problems: [String] = RegressionExpect.digestAlterationProblems(
            copy, parts: ColorVaultsRegression.parts,
            check: { (catalog: Curriculum, digest: String) -> [RegressionFailure] in
                ColorVaultsRegression.check(catalog: catalog, digest: digest)
            })
        #expect(problems == [])
        #expect(RegressionExpect.digestFailure.text == "level catalog digest")
    }

    /// Row 10.
    @Test func aChangedContrastIsNamed() throws {
        let base: Entry = try Self.entry("cv-001")
        try #require(base.contrast != nil)
        try Self.expect(["target"], of: Self.altered(base, dropsContrast: true), "no contrast")
    }
}
