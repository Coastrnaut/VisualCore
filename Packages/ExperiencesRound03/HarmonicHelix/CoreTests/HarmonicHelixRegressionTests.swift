// HarmonicHelixRegressionTests — feature R03-G01-09 T-R03G0109-004 (agent B) (FR-R03G0109-001, 002, 003;
// SC-R03G0109-001, 002; counterexample 2; research D1, D2; data-model.md §HelixRegressionFailure;
// contracts/regression.md). Written before the code it proves.
// - The shipped catalog gives 0 failures, checked per band of 20 levels so each case stays under 10 s
//   (`PROBE regression band=<b> levels=20 failures=<f>`); the pin equals the R03-G01-03 test's pin and the digest.
// - 100 of 100 stored witnesses replay through `HarmonicHelixPlay` (`HarmonicHelixReplay.verify`) to a solve in
//   exactly their recorded moves, within each level's budget.
// - The five catalog alteration kinds (geometry, budget, witness turn, target, curriculum digest) are applied to an
//   in-memory copy; each per-level kind is checked with `HelixRegression.check(entry:)` on the altered entry alone
//   (one re-solve, not 100) and an untouched level gives no failure; the digest kind is checked on a two-level
//   catalog copy (hh-001, hh-002, which passes against its own digest) given a digest with one hex digit changed:
//   exactly `level catalog digest`. A budget below the fewest names `budget` (with `witness`); a reversed witness
//   turn names `witness` or `target`.
// - Counterexample 2: hh-037's budget lowered below its fewest moves gives `level hh-037 budget`.
// Why each alteration must fail: a witness with one turn reversed ends at circular distance moves − 2 or less from
// the start, closer than the certified fewest, so it cannot solve; a ring moved 400,000 grid units aside is threaded
// by no setting, so the witness misses it and the re-solve is not `moves`; a target one step off differs from the
// solver's unique minimal target; a budget below the fewest moves refuses the witness's last turn.
// R03-G03-09 T-R03G0309-008 (agent E): adopts the shared `RegressionCheck` (VisualCoreExperience) that
// `HelixRegression.check` is now built on; the digest alteration also proves the shared item and part names. Test
// names, alterations, texts and PROBE lines are unchanged.
// R03-G04-09 T-R03G0409-010 (agent G): the failure texts, the well-formed shape, the band loop with its PROBE line
// and the one-hex-digit digest flip are the shared `RegressionExpect` (VisualCoreTestSupport, lift L3). Test names,
// alterations, texts and PROBE lines are unchanged.
// R03-G05-09 T-R03G0509-010 (agent M): the two-level copy, the parts named for a level and the digest alteration
// body are the shared `RegressionExpect.pair`, `RegressionExpect.parts` and `RegressionExpect.digestAlterationProblems`
// (lift M4, VisualCoreTestSupport), with `HelixCurriculum` declared a `RegressionCurriculum` below. Test names,
// alterations and PROBE lines are unchanged.
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreMath
import VisualCoreTestSupport
@testable import HarmonicHelixCore

@Suite struct HarmonicHelixRegressionTests {
    typealias Curriculum = HelixCurriculum
    typealias Entry = HelixCurriculumEntry
    typealias Level = HarmonicHelixLevel
    typealias Failure = HelixRegressionFailure

    /// The level count of the shipped catalog.
    static let levelCount: Int = 100
    /// The grid units a geometry alteration moves ring 0 along x (no spiral reaches it; within ±1,000,000).
    static let ringShift: Int = 400_000

    // MARK: Shared values

    /// The bundled catalog, loaded once per process.
    static let loaded: Result<Curriculum, HelixCurriculumError> = loadCatalog()

    /// Loads the bundled catalog.
    static func loadCatalog() -> Result<Curriculum, HelixCurriculumError> {
        do throws(HelixCurriculumError) {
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
        throw HelixCurriculumError.resource
    }

    /// `base` with `level`, `turns` and `target` replaced (moves = turns.count); every other field kept.
    static func entry(_ base: Entry, level: Level, turns: [HelixMove], target: [Int]) -> Entry {
        Entry(index: base.index, band: base.band, level: level, target: target, turns: turns, moves: turns.count,
              solvingSettings: base.solvingSettings, contrast: base.contrast, idea: base.idea, note: base.note,
              palette: base.palette, variety: base.variety)
    }

    /// `base` rebuilt through the checked initializer with `rings` and `budget` replaced.
    static func level(_ base: Level, rings: [HelixRing], budget: Int) throws -> Level {
        try Level(id: base.id, spirals: base.spirals, dials: base.dials, rings: rings, volumes: base.volumes,
                  budget: budget, spin: base.spin, certifiedImpossible: base.certifiedImpossible)
    }

    /// An in-memory copy of the shipped catalog holding `altered` then `untouched` (id, seed, rejections kept; the
    /// shared `RegressionExpect.pair`).
    static func pair(_ altered: Entry, _ untouched: Entry) throws -> Curriculum {
        let shipped: Curriculum = try catalog()
        return RegressionExpect.pair(altered, untouched, shipped: shipped)
    }

    /// The failures of `copy` checked against its own digest.
    static func failures(_ copy: Curriculum) -> [Failure] {
        HelixRegression.check(catalog: copy, digest: copy.digest)
    }

    /// The parts named for level `id` in `failures`, in order (the shared `RegressionExpect.parts`).
    static func parts(_ failures: [Failure], level id: String) -> [String] {
        RegressionExpect.parts(failures, level: id)
    }

    /// The texts of `failures`, in order (the shared `RegressionExpect.texts`).
    static func texts(_ failures: [Failure]) -> [String] {
        RegressionExpect.texts(failures)
    }

    /// Checks the shape every failure list must have: sorted, each text "level <level> <part>", parts known (the
    /// shared `RegressionExpect.wellFormed`; each problem is recorded as an issue).
    static func expectWellFormed(_ failures: [Failure]) {
        for problem in RegressionExpect.wellFormed(failures, parts: HelixRegression.parts) {
            Issue.record(Comment(rawValue: problem))
        }
    }

    // MARK: Shipped catalog (SC-001)

    /// The five bands of 20 levels; each band is its own test case so each stays under 10 s (FR-R03G0109-012).
    static let bands: [Int] = [0, 1, 2, 3, 4]

    @Test(arguments: bands) func shippedBandHasNoFailures(band: Int) throws {
        let catalog: Curriculum = try Self.catalog()
        #expect(catalog.entries.count == Self.levelCount)
        let checked: RegressionBand = RegressionExpect.band(
            entries: catalog.entries, band: band, size: 20, index: { (entry: Entry) -> Int in entry.index },
            check: { (entry: Entry) -> [Failure] in HelixRegression.check(entry: entry) })
        #expect(checked.levels == 20)
        #expect(checked.failures.isEmpty, "failures: \(Self.texts(checked.failures))")
    }

    @Test func shippedCatalogDigestIsPinned() throws {
        let catalog: Curriculum = try Self.catalog()
        #expect(catalog.digest == HelixRegression.pinnedCurriculumDigest)
    }

    @Test func pinnedDigestAgreesWithCurriculumPinAndCatalog() throws {
        // The R03-G01-03 pin lives in HarmonicHelixCurriculumTests (HarmonicHelixReplayTests pins the replay
        // script's digest, a different value).
        let catalog: Curriculum = try Self.catalog()
        #expect(HelixRegression.pinnedCurriculumDigest.count == 64)
        #expect(HelixRegression.pinnedCurriculumDigest == HarmonicHelixCurriculumTests.pinnedDigest)
        #expect(HelixRegression.pinnedCurriculumDigest == catalog.digest)
    }

    @Test func everyWitnessReplaysInExactlyItsMoves() throws {
        let catalog: Curriculum = try Self.catalog()
        var solved: Int = 0
        for entry in catalog.entries {
            let witness: HelixWitness = HelixWitness(target: entry.target, turns: entry.turns, moves: entry.moves,
                                                     solvingSettings: entry.solvingSettings, work: 0,
                                                     contrast: entry.contrast, noContrast: entry.contrast == nil)
            let replays: Bool = HarmonicHelixReplay.verify(entry.level, witness: witness)
            #expect(replays, "\(entry.level.id): the witness solves")
            #expect(entry.moves == entry.turns.count, "\(entry.level.id): moves equal the turns")
            #expect(entry.moves <= entry.level.budget, "\(entry.level.id): moves within the budget")
            if replays { solved += 1 }
        }
        #expect(solved == Self.levelCount)
    }

    // MARK: Catalog alterations (FR-003, SC-002)

    @Test func untouchedPairHasNoFailures() throws {
        let copy: Curriculum = try Self.pair(try Self.entry("hh-001"), try Self.entry("hh-002"))
        let failures: [Failure] = Self.failures(copy)
        #expect(failures.isEmpty, "failures: \(Self.texts(failures))")
    }

    @Test func geometryAlterationIsNamed() throws {
        let base: Entry = try Self.entry("hh-001")
        var rings: [HelixRing] = base.level.rings
        let first: HelixRing = rings[0]
        let moved: GridPoint = GridPoint(x: first.centre.x + Self.ringShift, y: first.centre.y, z: first.centre.z)
        rings[0] = HelixRing(spiral: first.spiral, order: first.order, centre: moved, radius: first.radius)
        let level: Level = try Self.level(base.level, rings: rings, budget: base.level.budget)
        let altered: Entry = Self.entry(base, level: level, turns: base.turns, target: base.target)
        let failures: [Failure] = HelixRegression.check(entry: altered)
        Self.expectWellFormed(failures)
        let named: [String] = Self.parts(failures, level: "hh-001")
        #expect(named.contains("witness"), "parts: \(named)")
        #expect(named.contains("fewest"), "parts: \(named)")
        let other: [Failure] = HelixRegression.check(entry: try Self.entry("hh-002"))
        #expect(other.isEmpty, "untouched hh-002: \(Self.texts(other))")
        #expect(failures.count == named.count, "only hh-001 fails: \(Self.texts(failures))")
    }

    @Test func budgetAlterationIsNamed() throws {
        let base: Entry = try Self.entry("hh-001")
        #expect(base.moves >= 2)
        let level: Level = try Self.level(base.level, rings: base.level.rings, budget: base.moves - 1)
        let altered: Entry = Self.entry(base, level: level, turns: base.turns, target: base.target)
        let failures: [Failure] = HelixRegression.check(entry: altered)
        Self.expectWellFormed(failures)
        #expect(Self.texts(failures).contains("level hh-001 budget"), "failures: \(Self.texts(failures))")
        let other: [Failure] = HelixRegression.check(entry: try Self.entry("hh-002"))
        #expect(other.isEmpty, "untouched hh-002: \(Self.texts(other))")
        #expect(failures.count == Self.parts(failures, level: "hh-001").count)
    }

    @Test func witnessTurnAlterationIsNamed() throws {
        let base: Entry = try Self.entry("hh-001")
        var turns: [HelixMove] = base.turns
        #expect(!turns.isEmpty)
        turns[0] = HelixMove(dial: turns[0].dial, delta: -turns[0].delta)
        let altered: Entry = Self.entry(base, level: base.level, turns: turns, target: base.target)
        let failures: [Failure] = HelixRegression.check(entry: altered)
        Self.expectWellFormed(failures)
        let named: [String] = Self.parts(failures, level: "hh-001")
        #expect(named.contains("witness") || named.contains("target"), "failures: \(Self.texts(failures))")
        let other: [Failure] = HelixRegression.check(entry: try Self.entry("hh-002"))
        #expect(other.isEmpty, "untouched hh-002: \(Self.texts(other))")
        #expect(failures.count == Self.parts(failures, level: "hh-001").count)
    }

    @Test func targetAlterationIsNamed() throws {
        let base: Entry = try Self.entry("hh-001")
        var target: [Int] = base.target
        let steps: Int = base.level.dials[0].steps
        target[0] = (target[0] + 1) % steps
        let altered: Entry = Self.entry(base, level: base.level, turns: base.turns, target: target)
        let failures: [Failure] = HelixRegression.check(entry: altered)
        Self.expectWellFormed(failures)
        #expect(Self.texts(failures).contains("level hh-001 target"), "failures: \(Self.texts(failures))")
        let other: [Failure] = HelixRegression.check(entry: try Self.entry("hh-002"))
        #expect(other.isEmpty, "untouched hh-002: \(Self.texts(other))")
        #expect(failures.count == Self.parts(failures, level: "hh-001").count)
    }

    @Test func curriculumDigestAlterationIsNamed() throws {
        let copy: Curriculum = try Self.pair(try Self.entry("hh-001"), try Self.entry("hh-002"))
        #expect(HelixRegression.catalogItem == RegressionCheck.catalogItem)
        let problems: [String] = RegressionExpect.digestAlterationProblems(
            copy, parts: HelixRegression.parts,
            check: { (catalog: Curriculum, digest: String) -> [Failure] in
                HelixRegression.check(catalog: catalog, digest: digest)
            })
        for problem in problems { Issue.record(Comment(rawValue: problem)) }
    }

    // MARK: Counterexample 2

    @Test func hh037BudgetBelowFewestIsNamed() throws {
        let base: Entry = try Self.entry("hh-037")
        #expect(base.moves >= 2)
        let level: Level = try Self.level(base.level, rings: base.level.rings, budget: base.moves - 1)
        let altered: Entry = Self.entry(base, level: level, turns: base.turns, target: base.target)
        let failures: [Failure] = HelixRegression.check(entry: altered)
        Self.expectWellFormed(failures)
        #expect(Self.texts(failures).contains("level hh-037 budget"), "failures: \(Self.texts(failures))")
        let other: [Failure] = HelixRegression.check(entry: try Self.entry("hh-001"))
        #expect(other.isEmpty, "untouched hh-001: \(Self.texts(other))")
        #expect(failures.count == Self.parts(failures, level: "hh-037").count)
    }
}

/// The Helix curriculum has the shape of the shared regression catalog (R03-G05-09 lift M4).
extension HelixCurriculum: RegressionCurriculum {}
