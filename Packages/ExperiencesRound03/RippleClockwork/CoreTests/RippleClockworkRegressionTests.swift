// RippleClockworkRegressionTests — feature R03-G02-09 T-R03G0209-009 (agent F) (FR-R03G0209-001, 002, 003, 012;
// SC-R03G0209-001, 002; counterexample 2; analysis amendment A3; contracts/regression.md). Written before the code it
// proves.
// - The shipped catalog gives 0 failures, checked per band of 20 levels so each case stays under 10 s
//   (`PROBE regression band=<b> levels=20 failures=<f>`); the pin equals the R03-G02-03 test's pin and the digest.
// - 100 of 100 stored witnesses replay through `RippleClockworkPlay` (`RippleClockworkReplay.verify`) to a solve in
//   exactly their recorded moves, within each level's budget.
// - The five catalog alteration kinds (geometry, budget, witness move, target, curriculum digest) are applied to an
//   in-memory copy; each per-level kind is checked with `RippleRegression.check(entry:)` on the altered entry alone
//   (one re-solve, not 100) and the untouched rc-002 gives no failure; the digest kind is checked on a two-level
//   catalog copy (rc-001, rc-002, which passes against its own digest) given a digest with one hex digit changed:
//   exactly `level catalog digest`. Each kind names its level and exactly the parts its definition implies.
// - Counterexample 2: rc-037's budget lowered below its fewest moves gives `level rc-037 budget` (and the witness
//   replay fails with it: `level rc-037 witness`).
// Why each alteration gives exactly its parts (rc-001: one dial of 16 steps from 1, target 5, 4 moves of +1, one
// solving setting): node 0 moved 400,000 grid units along x lies outside |x| ≤ 262,144 plus its radius, so no setting
// holds it: the witness commit is blocked (`witness`) and the solver finds nothing (`fewest`), with no target to
// compare. A budget below the move count refuses the last move (`budget`, `witness`); the solver ignores the budget.
// The first move reversed ends at step 3, not the one solving setting 5, so only the replay fails (`witness`). A
// target one step off differs from both the replay's and the solver's target (`target`) while the replay still solves
// in its moves. A stored move count one above the moves fails the count check (`witness`) and the re-solve count
// (`fewest`).
// R03-G03-09 T-R03G0309-007 (agent D): adopts the shared `RegressionCheck` (VisualCoreExperience) under
// `RippleRegression`; every case and expectation is unchanged, and `namesAndPartsAreFixed` also proves the game's
// catalog item and digest part are the shared ones.
// R03-G04-09 T-R03G0409-009 (agent F): the texts, expected texts, well-formedness check, digest flip and band loop
// are the shared `RegressionExpect` (VisualCoreTestSupport); every case, expectation and PROBE line is unchanged.
// R03-G05-09 T-R03G0509-009 (agent L): the two-level copy and the curriculum-digest alteration body are the shared
// `RegressionExpect.pair(_:_:shipped:)` and `RegressionExpect.digestAlterationProblems` (lift M4, through the empty
// `ClockCurriculum: RegressionCurriculum` conformance below); every case, expectation and issue text is unchanged.
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreMath
import VisualCoreSimulation
import VisualCoreTestSupport
@testable import RippleClockworkCore

@Suite struct RippleClockworkRegressionTests {
    typealias Curriculum = ClockCurriculum
    typealias Entry = ClockCurriculumEntry
    typealias Level = RippleClockworkLevel
    typealias Failure = RegressionFailure

    /// The level count of the shipped catalog.
    static let levelCount: Int = 100
    /// The grid units a geometry alteration moves node 0 along x (beyond every reachable |x| ≤ 262,144 plus the
    /// node radius; within ±1,000,000).
    static let nodeShift: Int = 400_000

    // MARK: Shared values

    /// The bundled catalog, loaded once per process.
    static let loaded: Result<Curriculum, ClockCurriculumError> = loadCatalog()

    /// Loads the bundled catalog.
    static func loadCatalog() -> Result<Curriculum, ClockCurriculumError> {
        do throws(ClockCurriculumError) {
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
        throw ClockCurriculumError.resource
    }

    /// `base` with `level`, `moves`, `moveCount` and `target` replaced; every other field kept.
    static func entry(_ base: Entry, level: Level, moves: [ClockMove], moveCount: Int, target: ClockSettings) -> Entry {
        Entry(index: base.index, band: base.band, level: level, target: target, moves: moves, moveCount: moveCount,
              solvingSettings: base.solvingSettings, contrast: base.contrast, idea: base.idea, note: base.note,
              palette: base.palette, variety: base.variety)
    }

    /// `base` rebuilt through the checked initializer with `nodes` and `budget` replaced.
    static func level(_ base: Level, nodes: [ClockNode], budget: Int) throws -> Level {
        try Level(id: base.id, gears: base.gears, dials: base.dials, ratios: base.ratios, nodes: nodes,
                  volumes: base.volumes, budget: budget, certifiedImpossible: base.certifiedImpossible)
    }

    /// An in-memory copy of the shipped catalog holding `altered` then `untouched` (id, seed, rejections kept).
    /// (`RegressionExpect.pair`).
    static func pair(_ altered: Entry, _ untouched: Entry) throws -> Curriculum {
        RegressionExpect.pair(altered, untouched, shipped: try catalog())
    }

    /// The failures of `copy` checked against its own digest.
    static func failures(_ copy: Curriculum) -> [Failure] {
        RippleRegression.check(catalog: copy, digest: copy.digest)
    }

    /// The texts of `failures`, in order (`RegressionExpect.texts`).
    static func texts(_ failures: [Failure]) -> [String] {
        RegressionExpect.texts(failures)
    }

    /// The texts "level <id> <part>" of `parts`, sorted by part (the order `check` returns them in;
    /// `RegressionExpect.expectedTexts`).
    static func expected(_ id: String, _ parts: [String]) -> [String] {
        RegressionExpect.expectedTexts(level: id, parts: parts)
    }

    /// Checks the shape every failure list must have: sorted, each text "level <level> <part>", parts known
    /// (`RegressionExpect.wellFormed`; one issue per problem, with the problem's text).
    static func expectWellFormed(_ failures: [Failure]) {
        for problem in RegressionExpect.wellFormed(failures, parts: RippleRegression.parts) {
            Issue.record("\(problem)")
        }
    }

    /// Checks that the untouched rc-002 gives no failure.
    static func expectUntouchedPasses() throws {
        let other: [Failure] = RippleRegression.check(entry: try Self.entry("rc-002"))
        #expect(other.isEmpty, "untouched rc-002: \(Self.texts(other))")
    }

    // MARK: Shipped catalog (SC-001)

    /// The five bands of 20 levels; each band is its own test case so each stays under 10 s (FR-R03G0209-012).
    static let bands: [Int] = [0, 1, 2, 3, 4]

    @Test(arguments: bands) func shippedBandHasNoFailures(band: Int) throws {
        let catalog: Curriculum = try Self.catalog()
        #expect(catalog.entries.count == Self.levelCount)
        let checked: RegressionBand = RegressionExpect.band(
            entries: catalog.entries, band: band, size: 20, index: { (entry: Entry) -> Int in entry.index },
            check: { (entry: Entry) -> [Failure] in RippleRegression.check(entry: entry) })
        #expect(checked.levels == 20)
        #expect(checked.failures.isEmpty, "failures: \(Self.texts(checked.failures))")
    }

    @Test func shippedCatalogDigestIsPinned() throws {
        let catalog: Curriculum = try Self.catalog()
        #expect(catalog.digest == RippleRegression.pinnedCurriculumDigest)
    }

    @Test func pinnedDigestAgreesWithCurriculumPinAndCatalog() throws {
        // The R03-G02-03 pin lives in RippleClockworkCurriculumTests of this test target.
        let catalog: Curriculum = try Self.catalog()
        #expect(RippleRegression.pinnedCurriculumDigest.count == 64)
        #expect(RippleRegression.pinnedCurriculumDigest == RippleClockworkCurriculumTests.pinnedDigest)
        #expect(RippleRegression.pinnedCurriculumDigest == catalog.digest)
    }

    @Test func namesAndPartsAreFixed() {
        #expect(RippleRegression.catalogItem == "catalog")
        #expect(RippleRegression.parts == ["witness", "budget", "fewest", "target", "digest"])
        #expect(RippleRegression.catalogItem == RegressionCheck.catalogItem)
        #expect(RippleRegression.parts.last == RegressionCheck.digestPart)
    }

    @Test func everyWitnessReplaysInExactlyItsMoves() throws {
        let catalog: Curriculum = try Self.catalog()
        var solved: Int = 0
        for entry in catalog.entries {
            let witness: ClockWitness = ClockWitness(target: entry.target, moves: entry.moves,
                                                     solvingSettings: entry.solvingSettings, work: 0,
                                                     contrast: entry.contrast, noContrast: entry.contrast == nil)
            let replays: Bool = RippleClockworkReplay.verify(entry.level, witness: witness)
            #expect(replays, "\(entry.level.id): the witness solves")
            #expect(entry.moveCount == entry.moves.count, "\(entry.level.id): the count equals the moves")
            #expect(entry.moveCount <= entry.level.budget, "\(entry.level.id): moves within the budget")
            #expect(RippleRegression.replay(entry) == entry.target, "\(entry.level.id): the replay ends at the target")
            if replays { solved += 1 }
        }
        #expect(solved == Self.levelCount)
    }

    // MARK: Catalog alterations (FR-003, SC-002)

    @Test func alteredLevelIsTheReferenceLevel() throws {
        // The exact part sets below rely on rc-001's shape: one dial, 4 moves, one solving setting, budget above 4.
        let base: Entry = try Self.entry("rc-001")
        #expect(base.level.dials.count == 1)
        #expect(base.level.ratios.isEmpty)
        #expect(base.moveCount == 4)
        #expect(base.solvingSettings == 1)
        #expect(base.level.budget > base.moveCount)
    }

    @Test func untouchedPairHasNoFailures() throws {
        let copy: Curriculum = try Self.pair(try Self.entry("rc-001"), try Self.entry("rc-002"))
        let failures: [Failure] = Self.failures(copy)
        #expect(failures.isEmpty, "failures: \(Self.texts(failures))")
    }

    @Test func geometryAlterationIsNamed() throws {
        let base: Entry = try Self.entry("rc-001")
        var nodes: [ClockNode] = base.level.nodes
        let first: ClockNode = nodes[0]
        let moved: GridPoint = GridPoint(x: first.centre.x + Self.nodeShift, y: first.centre.y, z: first.centre.z)
        nodes[0] = ClockNode(order: first.order, centre: moved, radius: first.radius, tick: first.tick)
        let level: Level = try Self.level(base.level, nodes: nodes, budget: base.level.budget)
        let altered: Entry = Self.entry(base, level: level, moves: base.moves, moveCount: base.moveCount,
                                        target: base.target)
        let failures: [Failure] = Self.failures(try Self.pair(altered, try Self.entry("rc-002")))
        Self.expectWellFormed(failures)
        #expect(Self.texts(failures) == Self.expected("rc-001", ["witness", "fewest"]),
                "failures: \(Self.texts(failures))")
    }

    @Test func budgetAlterationIsNamed() throws {
        let base: Entry = try Self.entry("rc-001")
        let level: Level = try Self.level(base.level, nodes: base.level.nodes, budget: base.moveCount - 1)
        let altered: Entry = Self.entry(base, level: level, moves: base.moves, moveCount: base.moveCount,
                                        target: base.target)
        let failures: [Failure] = RippleRegression.check(entry: altered)
        Self.expectWellFormed(failures)
        #expect(Self.texts(failures) == Self.expected("rc-001", ["budget", "witness"]),
                "failures: \(Self.texts(failures))")
        try Self.expectUntouchedPasses()
    }

    @Test func witnessMoveAlterationIsNamed() throws {
        let base: Entry = try Self.entry("rc-001")
        var moves: [ClockMove] = base.moves
        moves[0] = ClockMove(control: moves[0].control, delta: -moves[0].delta)
        let altered: Entry = Self.entry(base, level: base.level, moves: moves, moveCount: base.moveCount,
                                        target: base.target)
        let failures: [Failure] = RippleRegression.check(entry: altered)
        Self.expectWellFormed(failures)
        #expect(Self.texts(failures) == Self.expected("rc-001", ["witness"]), "failures: \(Self.texts(failures))")
        try Self.expectUntouchedPasses()
    }

    @Test func witnessCountAlterationIsNamed() throws {
        let base: Entry = try Self.entry("rc-001")
        let altered: Entry = Self.entry(base, level: base.level, moves: base.moves, moveCount: base.moveCount + 1,
                                        target: base.target)
        let failures: [Failure] = RippleRegression.check(entry: altered)
        Self.expectWellFormed(failures)
        #expect(Self.texts(failures) == Self.expected("rc-001", ["witness", "fewest"]),
                "failures: \(Self.texts(failures))")
        try Self.expectUntouchedPasses()
    }

    @Test func targetAlterationIsNamed() throws {
        let base: Entry = try Self.entry("rc-001")
        var target: ClockSettings = base.target
        let steps: Int = base.level.dials[0].steps
        target.dialSteps[0] = (target.dialSteps[0] + 1) % steps
        let altered: Entry = Self.entry(base, level: base.level, moves: base.moves, moveCount: base.moveCount,
                                        target: target)
        let failures: [Failure] = RippleRegression.check(entry: altered)
        Self.expectWellFormed(failures)
        #expect(Self.texts(failures) == Self.expected("rc-001", ["target"]), "failures: \(Self.texts(failures))")
        try Self.expectUntouchedPasses()
    }

    @Test func curriculumDigestAlterationIsNamed() throws {
        let copy: Curriculum = try Self.pair(try Self.entry("rc-001"), try Self.entry("rc-002"))
        // The flipped digest differs, the failures are well formed and exactly `level catalog digest`.
        let problems: [String] = RegressionExpect.digestAlterationProblems(
            copy, parts: RippleRegression.parts,
            check: { (catalog: Curriculum, digest: String) -> [Failure] in
                RippleRegression.check(catalog: catalog, digest: digest)
            })
        for problem in problems {
            Issue.record(Comment(rawValue: problem))
        }
    }

    // MARK: Counterexample 2

    @Test func rc037BudgetBelowFewestIsNamed() throws {
        let base: Entry = try Self.entry("rc-037")
        #expect(base.moveCount >= 2)
        let level: Level = try Self.level(base.level, nodes: base.level.nodes, budget: base.moveCount - 1)
        let altered: Entry = Self.entry(base, level: level, moves: base.moves, moveCount: base.moveCount,
                                        target: base.target)
        let failures: [Failure] = RippleRegression.check(entry: altered)
        Self.expectWellFormed(failures)
        #expect(Self.texts(failures).contains("level rc-037 budget"), "failures: \(Self.texts(failures))")
        #expect(Self.texts(failures) == Self.expected("rc-037", ["budget", "witness"]),
                "failures: \(Self.texts(failures))")
        let other: [Failure] = RippleRegression.check(entry: try Self.entry("rc-001"))
        #expect(other.isEmpty, "untouched rc-001: \(Self.texts(other))")
    }
}

/// The shape the shared regression fixtures read (`RegressionExpect.pair`, `digestAlterationProblems`); every
/// requirement is already public on `ClockCurriculum`.
extension ClockCurriculum: RegressionCurriculum {}
