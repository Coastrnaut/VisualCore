// BesselFountainRegressionTests — feature R03-G07-09 T-R03G0709-004 (agent A) (FR-R03G0709-001 … 003;
// SC-R03G0709-001, 002; counterexample 2; research D2, D3; analysis amendment A3; data-model.md §RegressionFailure;
// contracts/regression.md). Written before the code it proves.
// - The shipped catalog gives 0 failures, checked per band of 20 levels through the shared `RegressionExpect.band` so
//   each case stays under 10 s (`PROBE regression band=<b> levels=20 failures=<f>`); the pin equals the R03-G07-03
//   curriculum test's pin and the catalog's digest.
// - 100 of 100 stored witnesses, played through `BesselFountainPlay` as a player would (each stored `FountainMove` as
//   `.step(slot:dial:direction:control:tick:)` with the canonical control `BesselFountainAction.controlID(slot:dial:)`
//   on ticks 1 … n, then `commit` on tick n + 1), raise the fountain in exactly their `stepCount` steps, within the
//   budget, ending on the stored target.
// - The five catalog alteration kinds (level layout, budget, witness target, witness steps, curriculum digest) are
//   applied to an in-memory copy of two levels (the altered one and an untouched neighbour, `RegressionExpect.pair`)
//   checked against its own digest, so the altered level is named and no other level fails; the digest kind is the
//   untouched pair given a digest with its last hex digit changed (`RegressionExpect.digestAlterationProblems`):
//   exactly `level catalog digest`.
// - Level layout (research D2, "a crown band moved"): a fixed list of alterations in catalog order, per crown its
//   window moved up by its width + 1, then down by its width + 1 (so the moved window shares no height with the
//   shipped one), then the crown removed (levels of two or more crowns); an alteration the level's checks refuse (a
//   window out of range, or a start that then already rises) is left out. The first whose failures name `unique` or
//   `fewest` is used and printed as `PROBE geometry-alteration <level> <kind>`, so the choice is pinned by the run,
//   not guessed. Why it must fail: the shipped target passes every crown at heights inside the shipped windows; a
//   window moved off every one of those heights is missed by the shipped target, so the old raising setting is gone
//   and either none remains (unsolvable: `fewest`) or another, different one does (its step count, changed slots or
//   steps differ: `fewest` or `moves`, and `target`); a removed crown is one constraint fewer, so the old setting
//   still rises with others (`unique`) or a nearer one does (`fewest`). The replay of the stored steps then ends
//   blocked or on a setting that is no longer the only one (`witness`, `target` as they follow).
// - Counterexample 2 (A3): bf-037's budget lowered from 8 below its step count 5 (to 4) gives `level bf-037 budget`;
//   the play then refuses the fifth step (`budgetExhausted`), so `witness` is named with it, and nothing else.
// Why the other alterations must fail: a target with one adjustable slot's level changed is neither the replay's
// final setting nor the solver's unique target (`target` and `witness`); a stored step with its direction flipped
// differs from the solver's step list (`moves`) and the replay ends one level away from the only raising setting, so
// the commit does not raise the fountain (`witness`).
// Explicit types, plain loops; no clock, no random source.
import Testing
import VisualCoreExperience
import VisualCoreMath
import VisualCoreTestSupport
@testable import BesselFountainCore

@Suite struct BesselFountainRegressionTests {
    typealias Curriculum = FountainCurriculum
    typealias Entry = FountainCurriculumEntry
    typealias Level = BesselFountainLevel

    /// The level count of the shipped catalog.
    static let levelCount: Int = 100

    // MARK: Shared values

    /// The bundled catalog, loaded once per process.
    static let loaded: Result<Curriculum, FountainCurriculumError> = loadCatalog()

    /// Loads the bundled catalog.
    static func loadCatalog() -> Result<Curriculum, FountainCurriculumError> {
        do throws(FountainCurriculumError) {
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
        throw FountainCurriculumError.resource
    }

    /// `base` with `level`, `target` and `steps` replaced (stepCount = steps.count); every other field kept.
    static func entry(_ base: Entry, level: Level, target: FountainSetting, steps: [FountainMove]) -> Entry {
        Entry(index: base.index, band: base.band, level: level, target: target, steps: steps, stepCount: steps.count,
              changedSlots: base.changedSlots, raisingSettings: base.raisingSettings, contrast: base.contrast,
              idea: base.idea, note: base.note, palette: base.palette, variety: base.variety)
    }

    /// `base` rebuilt through the checked initializer with `crowns` and `budget` replaced.
    static func level(_ base: Level, crowns: [FountainCrown], budget: Int) throws -> Level {
        try Level(id: base.id, rings: base.rings, limit: base.limit, pump: base.pump, slots: base.slots,
                  crowns: crowns, lids: base.lids, budget: budget, certifiedImpossible: base.certifiedImpossible,
                  hold: base.hold, schema: base.schema)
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
        return FountainRegression.check(catalog: copy, digest: copy.digest)
    }

    /// Checks the shape every failure list must have: sorted, each text "level <level> <part>", parts known.
    static func expectWellFormed(_ failures: [RegressionFailure]) {
        let problems: [String] = RegressionExpect.wellFormed(failures, parts: FountainRegression.parts)
        #expect(problems.isEmpty, "problems: \(problems)")
    }

    /// The layout alterations of `base` in research D2's fixed order: per crown, its window moved up by its width
    /// + 1, then down by its width + 1, then (two or more crowns) the crown removed; each with a kind name. An
    /// alteration the level's checks refuse (window out of range, the start then already rising) is left out.
    static func geometryAlterations(_ base: Level) -> [(kind: String, level: Level)] {
        var result: [(kind: String, level: Level)] = []
        for (index, crown) in base.crowns.enumerated() {
            let shift: Int = crown.high - crown.low + 1
            let shifts: [(name: String, by: Int)] = [(name: "up", by: shift), (name: "down", by: -shift)]
            for item in shifts {
                var crowns: [FountainCrown] = base.crowns
                crowns[index] = FountainCrown(ring: crown.ring, low: crown.low + item.by, high: crown.high + item.by)
                if let level = try? Self.level(base, crowns: crowns, budget: base.budget) {
                    result.append((kind: "crown-\(item.name)-\(index)", level: level))
                }
            }
            if base.crowns.count > 1 {
                var crowns: [FountainCrown] = base.crowns
                crowns.remove(at: index)
                if let level = try? Self.level(base, crowns: crowns, budget: base.budget) {
                    result.append((kind: "crown-removed-\(index)", level: level))
                }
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
            check: { (entry: Entry) -> [RegressionFailure] in FountainRegression.check(entry: entry) })
        #expect(checked.levels == 20)
        #expect(checked.failures.isEmpty, "failures: \(RegressionExpect.texts(checked.failures))")
    }

    @Test func shippedCatalogDigestIsPinned() throws {
        let catalog: Curriculum = try Self.catalog()
        #expect(catalog.digest == FountainRegression.pinnedCurriculumDigest)
    }

    @Test func pinnedDigestAgreesWithCurriculumPinAndCatalog() throws {
        // The R03-G07-03 pin lives in BesselFountainCurriculumTests.
        let catalog: Curriculum = try Self.catalog()
        #expect(FountainRegression.pinnedCurriculumDigest.count == 64)
        #expect(FountainRegression.pinnedCurriculumDigest == BesselFountainCurriculumTests.pinnedDigest)
        #expect(FountainRegression.pinnedCurriculumDigest == catalog.digest)
    }

    @Test func partsAndCatalogItemAreTheContractNames() {
        #expect(FountainRegression.parts == ["witness", "budget", "fewest", "moves", "unique", "target", "digest"])
        #expect(FountainRegression.catalogItem == "catalog")
        #expect(FountainRegression.catalogItem == RegressionCheck.catalogItem)
    }

    @Test func everyWitnessRaisesTheFountainThroughThePlayInExactlyItsSteps() throws {
        let catalog: Curriculum = try Self.catalog()
        var solved: Int = 0
        for entry in catalog.entries {
            let id: String = entry.level.id
            #expect(entry.stepCount == entry.steps.count, "\(id): stepCount equals the steps")
            #expect(entry.stepCount <= entry.level.budget, "\(id): steps within the budget")
            var play: BesselFountainPlay = BesselFountainPlay(level: entry.level)
            var tick: Int = 1
            var refused: Bool = false
            for move in entry.steps {
                let action: BesselFountainAction = .step(
                    slot: move.slot, dial: move.dial, direction: move.direction,
                    control: BesselFountainAction.controlID(slot: move.slot, dial: move.dial), tick: tick)
                if case .failure = play.apply(action) { refused = true }
                tick += 1
            }
            if case .failure = play.apply(.commit(control: "commit", tick: tick)) { refused = true }
            let solves: Bool = !refused && play.state.status == .solved
                && play.state.movesSpent == entry.stepCount && play.state.setting == entry.target
            #expect(solves, "\(id): the witness raises the fountain in exactly \(entry.stepCount) steps on the target")
            #expect(FountainRegression.replay(entry) == entry.target, "\(id): the checker's replay agrees")
            if solves { solved += 1 }
        }
        #expect(solved == Self.levelCount)
    }

    // MARK: Catalog alterations (FR-003, SC-002)

    @Test func untouchedPairHasNoFailures() throws {
        let failures: [RegressionFailure] = try Self.pairFailures(try Self.entry("bf-001"))
        #expect(failures.isEmpty, "failures: \(RegressionExpect.texts(failures))")
    }

    @Test func geometryAlterationIsNamed() throws {
        let allowed: Set<String> = ["witness", "fewest", "moves", "unique", "target"]
        let entries: [Entry] = try Self.catalog().entries
        var chosen: (entry: Entry, kind: String)? = nil
        for base in entries where chosen == nil {
            for alteration in Self.geometryAlterations(base.level) where chosen == nil {
                let altered: Entry = Self.entry(base, level: alteration.level, target: base.target,
                                                steps: base.steps)
                // One level's own check while searching; the pair check below proves no other level fails.
                if Self.namesResolve(FountainRegression.check(entry: altered)) {
                    chosen = (entry: altered, kind: alteration.kind)
                }
            }
        }
        guard let chosen else {
            Issue.record("no crown-band alteration of the catalog was named unique or fewest")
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
        let base: Entry = try Self.entry("bf-037")
        #expect(base.level.budget == 8)
        #expect(base.stepCount == 5)
        let level: Level = try Self.level(base.level, crowns: base.level.crowns, budget: 4)
        let altered: Entry = Self.entry(base, level: level, target: base.target, steps: base.steps)
        let failures: [RegressionFailure] = try Self.pairFailures(altered)
        Self.expectWellFormed(failures)
        #expect(RegressionExpect.texts(failures).contains("level bf-037 budget"),
                "failures: \(RegressionExpect.texts(failures))")
        // The play refuses the fifth step once four are spent, so the witness is named with the budget.
        #expect(failures == RegressionExpect.expected(level: "bf-037", parts: ["budget", "witness"]),
                "failures: \(RegressionExpect.texts(failures))")
    }

    @Test func witnessTargetAlterationIsNamed() throws {
        let base: Entry = try Self.entry("bf-001")
        let adjustable: [Int] = base.level.adjustableSlots
        #expect(!adjustable.isEmpty)
        var terms: [DrumTerm] = base.target.slots
        if let slot = adjustable.first {
            let term: DrumTerm = terms[slot]
            let level: Int = term.level < base.level.limit ? term.level + 1 : term.level - 1
            terms[slot] = DrumTerm(mode: term.mode, level: level)
        }
        let target: FountainSetting = FountainSetting(slots: terms)
        #expect(target != base.target)
        let altered: Entry = Self.entry(base, level: base.level, target: target, steps: base.steps)
        let failures: [RegressionFailure] = try Self.pairFailures(altered)
        Self.expectWellFormed(failures)
        // The replay still raises the fountain, but on the shipped target, not the stored one: target and witness.
        #expect(failures == RegressionExpect.expected(level: "bf-001", parts: ["target", "witness"]),
                "failures: \(RegressionExpect.texts(failures))")
    }

    @Test func witnessStepsAlterationIsNamed() throws {
        let base: Entry = try Self.entry("bf-001")
        var steps: [FountainMove] = base.steps
        #expect(!steps.isEmpty)
        if let first = steps.first {
            steps[0] = FountainMove(slot: first.slot, dial: first.dial, direction: -first.direction)
        }
        #expect(steps != base.steps)
        let altered: Entry = Self.entry(base, level: base.level, target: base.target, steps: steps)
        let failures: [RegressionFailure] = try Self.pairFailures(altered)
        Self.expectWellFormed(failures)
        let named: [String] = RegressionExpect.parts(failures, level: "bf-001")
        #expect(named.contains("moves"), "failures: \(RegressionExpect.texts(failures))")
        #expect(named.contains("witness"), "failures: \(RegressionExpect.texts(failures))")
        #expect(failures.count == named.count, "only bf-001 fails: \(RegressionExpect.texts(failures))")
        for part in named {
            #expect(["witness", "moves", "target"].contains(part), "unexpected part \(part)")
        }
    }

    @Test func curriculumDigestAlterationIsNamed() throws {
        let copy: Curriculum = try Self.pair(try Self.entry("bf-001"))
        let problems: [String] = RegressionExpect.digestAlterationProblems(
            digest: copy.digest, parts: FountainRegression.parts,
            check: { (digest: String) -> [RegressionFailure] in
                FountainRegression.check(catalog: copy, digest: digest)
            })
        #expect(problems.isEmpty, "problems: \(problems)")
    }
}

/// The Bessel Fountain curriculum has the shape of the shared regression catalog (R03-G05-09 lift M4).
extension FountainCurriculum: RegressionCurriculum {}
