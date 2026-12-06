// GradientLocksmithRegressionTests — feature R03-G06-09 T-R03G0609-007 (agent A) (FR-R03G0609-001 … 003;
// SC-R03G0609-001, 002; counterexample 2; research D2, D3; analysis amendment A3; data-model.md §RegressionFailure;
// contracts/regression.md). Written before the code it proves.
// - The shipped catalog gives 0 failures, checked per band of 20 levels through the shared `RegressionExpect.band` so
//   each case stays under 10 s (`PROBE regression band=<b> levels=20 failures=<f>`); the pin equals the R03-G06-03
//   curriculum test's pin and the catalog's digest.
// - 100 of 100 stored witnesses, played through `GradientLocksmithPlay` as a player would (each stored `LockMove` as
//   `.turn(wheel:direction:control:tick:)` with the canonical control `wheel.<wheel>`, at ticks 0, 1, 2, …, then
//   `commit`), solve in exactly their `turnCount` turns, within the budget, ending on the stored target.
// - The five catalog alteration kinds (level layout, budget, witness target, witness turns, curriculum digest) are
//   applied to an in-memory copy of two levels (the altered one and an untouched neighbour, `RegressionExpect.pair`)
//   checked against its own digest, so the altered level is named and no other level fails; the digest kind is the
//   untouched pair given a digest with its last hex digit changed (`RegressionExpect.digestAlterationProblems`):
//   exactly `level catalog digest`.
// - Level layout (research D2): a fixed list of alterations in catalog order (each pin's delta moved one step on
//   1 … 11); the first whose failures name `unique` or `fewest` is used and printed as
//   `PROBE geometry-alteration <level> <kind>`, so the choice is pinned by the run, not guessed.
// - Counterexample 2 (A3): gl-037's budget lowered from 8 below its turn count 5 (to 4) gives `level gl-037 budget`;
//   the play then refuses the fifth turn (budget exhausted), so `witness` is named with it, and nothing else.
// Why each alteration must fail: a moved pin delta changes the opening space, so a second opening setting, a shorter
// one or none appears (`unique` or `fewest`, with `moves`, `target` or `witness` as they follow); a target with one
// wheel's offset changed is neither the replay's final offsets nor the solver's unique target (`target` and
// `witness`); a stored turn with its direction flipped differs from the solver's turn list (`moves`) and the replay
// ends one sector pair away from the only opening setting, so the commit does not solve (`witness`).
// Explicit types, plain loops; no clock, no random source.
import Testing
import VisualCoreExperience
import VisualCoreMath
import VisualCoreTestSupport
@testable import GradientLocksmithCore

@Suite struct GradientLocksmithRegressionTests {
    typealias Curriculum = LockCurriculum
    typealias Entry = LockCurriculumEntry
    typealias Level = GradientLocksmithLevel

    /// The level count of the shipped catalog.
    static let levelCount: Int = 100

    // MARK: Shared values

    /// The bundled catalog, loaded once per process.
    static let loaded: Result<Curriculum, LockCurriculumError> = loadCatalog()

    /// Loads the bundled catalog.
    static func loadCatalog() -> Result<Curriculum, LockCurriculumError> {
        do throws(LockCurriculumError) {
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
        throw LockCurriculumError.resource
    }

    /// `base` with `level`, `target` and `turns` replaced (turnCount = turns.count); every other field kept.
    static func entry(_ base: Entry, level: Level, target: LockOffsets, turns: [LockMove]) -> Entry {
        Entry(index: base.index, band: base.band, level: level, target: target, turns: turns, turnCount: turns.count,
              changedWheels: base.changedWheels, openingSettings: base.openingSettings, contrast: base.contrast,
              idea: base.idea, note: base.note, palette: base.palette, variety: base.variety)
    }

    /// `base` rebuilt through the checked initializer with `pins` and `budget` replaced.
    static func level(_ base: Level, pins: [LockPin], budget: Int) throws -> Level {
        try Level(id: base.id, sectors: base.sectors, wheels: base.wheels, pins: pins, budget: budget,
                  certifiedImpossible: base.certifiedImpossible, hold: base.hold, schema: base.schema)
    }

    /// An in-memory copy of the shipped catalog holding `altered` then its untouched neighbour (the shared
    /// `RegressionExpect.pair`: the next entry, the previous one for the last); id, seed and rejections kept.
    static func pair(_ altered: Entry) throws -> Curriculum {
        let shipped: Curriculum = try catalog()
        let at: Int = shipped.entries.firstIndex { (entry: Entry) -> Bool in entry.index == altered.index } ?? 0
        let neighbour: Entry = at + 1 < shipped.entries.count ? shipped.entries[at + 1] : shipped.entries[at - 1]
        return RegressionExpect.pair(altered, neighbour, shipped: shipped)
    }

    /// The failures of `altered` checked in a two-level copy with its untouched neighbour, against the copy's own
    /// digest (so only the per-level parts are judged).
    static func pairFailures(_ altered: Entry) throws -> [RegressionFailure] {
        let copy: Curriculum = try pair(altered)
        return LockRegression.check(catalog: copy, digest: copy.digest)
    }

    /// Checks the shape every failure list must have: sorted, each text "level <level> <part>", parts known.
    static func expectWellFormed(_ failures: [RegressionFailure]) {
        let problems: [String] = RegressionExpect.wellFormed(failures, parts: LockRegression.parts)
        #expect(problems.isEmpty, "problems: \(problems)")
    }

    /// The layout alterations of `base` in research D2's fixed order: each pin's delta moved one step on 1 … 11
    /// (11 wraps to 1), with a kind name. An alteration the level's checks refuse is left out.
    static func geometryAlterations(_ base: Level) -> [(kind: String, level: Level)] {
        var result: [(kind: String, level: Level)] = []
        for (index, pin) in base.pins.enumerated() {
            var pins: [LockPin] = base.pins
            pins[index] = LockPin(seam: pin.seam, spoke: pin.spoke, delta: pin.delta % 11 + 1)
            if let level = try? Self.level(base, pins: pins, budget: base.budget) {
                result.append((kind: "pin-delta-\(index)", level: level))
            }
        }
        return result
    }

    /// Whether `failures` name `unique` or `fewest` (the re-solve parts a layout alteration must reach).
    static func namesResolve(_ failures: [RegressionFailure]) -> Bool {
        for failure in failures where failure.part == "unique" || failure.part == "fewest" { return true }
        return false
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
            check: { (entry: Entry) -> [RegressionFailure] in LockRegression.check(entry: entry) })
        #expect(checked.levels == 20)
        #expect(checked.failures.isEmpty, "failures: \(RegressionExpect.texts(checked.failures))")
    }

    @Test func shippedCatalogDigestIsPinned() throws {
        let catalog: Curriculum = try Self.catalog()
        #expect(catalog.digest == LockRegression.pinnedCurriculumDigest)
    }

    @Test func pinnedDigestAgreesWithCurriculumPinAndCatalog() throws {
        // The R03-G06-03 pin lives in GradientLocksmithCurriculumTests.
        let catalog: Curriculum = try Self.catalog()
        #expect(LockRegression.pinnedCurriculumDigest.count == 64)
        #expect(LockRegression.pinnedCurriculumDigest == GradientLocksmithCurriculumTests.pinnedDigest)
        #expect(LockRegression.pinnedCurriculumDigest == catalog.digest)
    }

    @Test func partsAndCatalogItemAreTheContractNames() {
        #expect(LockRegression.parts == ["witness", "budget", "fewest", "moves", "unique", "target", "digest"])
        #expect(LockRegression.catalogItem == "catalog")
        #expect(LockRegression.catalogItem == RegressionCheck.catalogItem)
    }

    @Test func everyWitnessSolvesThroughThePlayInExactlyItsTurns() throws {
        let catalog: Curriculum = try Self.catalog()
        var solved: Int = 0
        for entry in catalog.entries {
            let id: String = entry.level.id
            #expect(entry.turnCount == entry.turns.count, "\(id): turnCount equals the turns")
            #expect(entry.turnCount <= entry.level.budget, "\(id): turns within the budget")
            var play: GradientLocksmithPlay = GradientLocksmithPlay(level: entry.level)
            var tick: Int = 0
            var refused: Bool = false
            for move in entry.turns {
                let action: GradientLocksmithAction = .turn(
                    wheel: move.wheel, direction: move.direction,
                    control: GradientLocksmithAction.controlID(wheel: move.wheel), tick: tick)
                if case .failure = play.apply(action) { refused = true }
                tick += 1
            }
            if case .failure = play.apply(.commit(control: "commit", tick: tick)) { refused = true }
            let solves: Bool = !refused && play.state.status == .solved
                && play.state.movesSpent == entry.turnCount && play.state.offsets == entry.target
            #expect(solves, "\(id): the witness solves in exactly \(entry.turnCount) turns on the target")
            #expect(LockRegression.replay(entry) == entry.target, "\(id): the checker's replay agrees")
            if solves { solved += 1 }
        }
        #expect(solved == Self.levelCount)
    }

    // MARK: Catalog alterations (FR-003, SC-002)

    @Test func untouchedPairHasNoFailures() throws {
        let failures: [RegressionFailure] = try Self.pairFailures(try Self.entry("gl-001"))
        #expect(failures.isEmpty, "failures: \(RegressionExpect.texts(failures))")
    }

    @Test func geometryAlterationIsNamed() throws {
        let allowed: Set<String> = ["witness", "fewest", "moves", "unique", "target"]
        let entries: [Entry] = try Self.catalog().entries
        var chosen: (entry: Entry, kind: String)? = nil
        for base in entries where chosen == nil {
            for alteration in Self.geometryAlterations(base.level) where chosen == nil {
                let altered: Entry = Self.entry(base, level: alteration.level, target: base.target,
                                                turns: base.turns)
                // One level's own check while searching; the pair check below proves no other level fails.
                if Self.namesResolve(LockRegression.check(entry: altered)) {
                    chosen = (entry: altered, kind: alteration.kind)
                }
            }
        }
        guard let chosen else {
            Issue.record("no pin-delta alteration of the catalog was named unique or fewest")
            return
        }
        let id: String = chosen.entry.level.id
        print("PROBE geometry-alteration \(id) \(chosen.kind)")
        let failures: [RegressionFailure] = try Self.pairFailures(chosen.entry)
        Self.expectWellFormed(failures)
        let named: [String] = RegressionExpect.parts(failures, level: id)
        let texts: [String] = RegressionExpect.texts(failures)
        #expect(named.contains("unique") || named.contains("fewest"), "\(id) \(chosen.kind) is named: \(texts)")
        #expect(failures.count == named.count, "only \(id) fails: \(texts)")
        for part in named {
            #expect(allowed.contains(part), "\(id) \(chosen.kind): unexpected part \(part)")
        }
    }

    @Test func budgetAlterationIsNamed() throws {
        // Counterexample 2 (research D2, amendment A3).
        let base: Entry = try Self.entry("gl-037")
        #expect(base.level.budget == 8)
        #expect(base.turnCount == 5)
        let level: Level = try Self.level(base.level, pins: base.level.pins, budget: 4)
        let altered: Entry = Self.entry(base, level: level, target: base.target, turns: base.turns)
        let failures: [RegressionFailure] = try Self.pairFailures(altered)
        Self.expectWellFormed(failures)
        #expect(RegressionExpect.texts(failures).contains("level gl-037 budget"),
                "failures: \(RegressionExpect.texts(failures))")
        // The play refuses the fifth turn once four are spent, so the witness is named with the budget.
        #expect(failures == RegressionExpect.expected(level: "gl-037", parts: ["budget", "witness"]),
                "failures: \(RegressionExpect.texts(failures))")
    }

    @Test func witnessTargetAlterationIsNamed() throws {
        let base: Entry = try Self.entry("gl-001")
        let free: [Int] = base.level.freeWheels
        #expect(!free.isEmpty)
        var wheels: [Int] = base.target.wheels
        if let wheel = free.first {
            wheels[wheel] = (wheels[wheel] + 1) % base.level.sectors
        }
        let target: LockOffsets = LockOffsets(wheels: wheels)
        #expect(target != base.target)
        let altered: Entry = Self.entry(base, level: base.level, target: target, turns: base.turns)
        let failures: [RegressionFailure] = try Self.pairFailures(altered)
        Self.expectWellFormed(failures)
        // The replay still solves, but on the shipped target, not the stored one: target and witness.
        #expect(failures == RegressionExpect.expected(level: "gl-001", parts: ["target", "witness"]),
                "failures: \(RegressionExpect.texts(failures))")
    }

    @Test func witnessTurnsAlterationIsNamed() throws {
        let base: Entry = try Self.entry("gl-001")
        var turns: [LockMove] = base.turns
        #expect(!turns.isEmpty)
        if let first = turns.first {
            turns[0] = LockMove(wheel: first.wheel, direction: -first.direction)
        }
        #expect(turns != base.turns)
        let altered: Entry = Self.entry(base, level: base.level, target: base.target, turns: turns)
        let failures: [RegressionFailure] = try Self.pairFailures(altered)
        Self.expectWellFormed(failures)
        let named: [String] = RegressionExpect.parts(failures, level: "gl-001")
        #expect(named.contains("moves"), "failures: \(RegressionExpect.texts(failures))")
        #expect(named.contains("witness"), "failures: \(RegressionExpect.texts(failures))")
        #expect(failures.count == named.count, "only gl-001 fails: \(RegressionExpect.texts(failures))")
        for part in named {
            #expect(["witness", "moves", "target"].contains(part), "unexpected part \(part)")
        }
    }

    @Test func curriculumDigestAlterationIsNamed() throws {
        let copy: Curriculum = try Self.pair(try Self.entry("gl-001"))
        let problems: [String] = RegressionExpect.digestAlterationProblems(
            digest: copy.digest, parts: LockRegression.parts,
            check: { (digest: String) -> [RegressionFailure] in LockRegression.check(catalog: copy, digest: digest) })
        #expect(problems.isEmpty, "problems: \(problems)")
    }
}

/// The Gradient Locksmith curriculum has the shape of the shared regression catalog (R03-G05-09 lift M4).
extension LockCurriculum: RegressionCurriculum {}
