// PolarWaveglassRegressionTests — feature R03-G09-09 T-R03G0909-018 (agent B) (FR-R03G0909-001 … 003;
// SC-R03G0909-001, 002; counterexample 2; research D2, D3; data-model.md §RegressionFailure;
// contracts/regression.md). Written before the code it proves.
// - The shipped catalog gives 0 failures, checked per band of 20 levels through the shared `RegressionExpect.band` so
//   each case stays under 10 s (`PROBE regression band=<b> levels=20 failures=<f>`, b = index / 20 with the 0-based
//   index); the pin equals the R03-G09-03 curriculum test's pin and the catalog's digest.
// - 100 of 100 stored witnesses, played through `PolarWaveglassPlay` as a player would (the actions of
//   `PolarWaveglassReplay.actions(for:)`: each stored move as `.step(control: "lens<i>.<dial>", direction:, tick:)`
//   on ticks 1 … n, then `.commit(tick: n + 1)`), solve the disk in exactly their `moveCount` moves, within the
//   budget, ending on the stored target.
// - The five catalog alteration kinds (level layout, budget, witness target, witness moves, curriculum digest) are
//   applied to an in-memory copy of two levels (the altered one and an untouched neighbour, `RegressionExpect.pair`)
//   checked against its own digest, so the altered level is named and no other level fails; the digest kind is the
//   untouched pair given a digest with its last hex digit changed (`RegressionExpect.digestAlterationProblems`):
//   exactly `level catalog digest`.
// - Level layout (research D2): the first catalog entry, in index order, and its first gate, in order, whose window
//   widened by one radius unit on each side (lo − 1 … hi + 1, kept within 1 … 511) is named `unique` (a second
//   solving setting). The test asserts such an entry exists and prints `PROBE layout <id> <parts>` (and the gate as
//   `PROBE layout-kind <id> gate-<g>-widened`), so the parts are pinned from the first run in research D2, never a
//   superset fixed in advance. Why it must fail: a wider window is one constraint looser, so the stored target still
//   solves and, for the chosen entry, another setting does too (`unique`); a nearer one may also change the fewest
//   moves (`fewest`, `moves`, `target`). Prediction (agent B, from an off-line model of the rim): pw-037's gate 1
//   (spoke 11, window 91 … 92 → 90 … 93) admits twist 10 beside the stored twist 9, one step farther from the start,
//   so only `unique` is named.
// - Counterexample 2: pw-037's budget lowered from 7 to 3, below its move count 4, gives `level pw-037 budget`; the
//   play then refuses the fourth step (`budgetExhausted`), so `witness` is named with it, and nothing else.
// - A stored `moveCount` other than the move list's length (pw-001: 2 → 3) gives `witness` (the replay is not run);
//   the re-solve's two moves then also differ from the stored count, so `fewest` joins it, and nothing else.
// Why the other alterations must fail: pw-001's target with lens 0's twist changed 0 → 1 is neither the replay's
// final setting nor the solver's unique target (`target` and `witness`); pw-001's first stored move `lens0.twist` −1
// flipped to +1 differs from the solver's move list (`moves`) and the replay ends on twist 2, the start, which does
// not solve (`witness`).
// Explicit types, plain loops; plain `catch` on typed throws; no clock, no random source.
import Testing
import VisualCoreExperience
import VisualCoreMath
import VisualCoreTestSupport
@testable import PolarWaveglassCore

@Suite struct PolarWaveglassRegressionTests {
    typealias Curriculum = PolarCurriculum
    typealias Entry = PolarCurriculumEntry
    typealias Level = PolarWaveglassLevel
    typealias Move = PolarWaveglassPuzzle.Move

    /// The level count of the shipped catalog.
    static let levelCount: Int = 100

    // MARK: Shared values

    /// The bundled catalog, loaded once per process.
    static let loaded: Result<Curriculum, PolarCurriculumError> = loadCatalog()

    /// Loads the bundled catalog.
    static func loadCatalog() -> Result<Curriculum, PolarCurriculumError> {
        do throws(PolarCurriculumError) {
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
        throw PolarCurriculumError.resource
    }

    /// `base` with `level`, `target`, `moves` and `moveCount` replaced; every other field kept.
    static func entry(_ base: Entry, level: Level, target: PolarSetting, moves: [Move], moveCount: Int) -> Entry {
        Entry(index: base.index, band: base.band, world: base.world, tier: base.tier, authored: base.authored,
              level: level, target: target, moves: moves, moveCount: moveCount,
              changedVariables: base.changedVariables, solutionCount: base.solutionCount, work: base.work,
              contrast: base.contrast, idea: base.idea, note: base.note, palette: base.palette,
              variety: base.variety)
    }

    /// `base` rebuilt through the checked initializer with `gates` and `budget` replaced.
    static func level(_ base: Level, gates: [Level.Gate], budget: Int) throws -> Level {
        try Level(id: base.id, base: base.base, lenses: base.lenses, gates: gates, shards: base.shards,
                  budget: budget, certifiedImpossible: base.certifiedImpossible, version: base.version)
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
        return PolarRegression.check(catalog: copy, digest: copy.digest)
    }

    /// Checks the shape every failure list must have: sorted, each text "level <level> <part>", parts known.
    static func expectWellFormed(_ failures: [RegressionFailure]) {
        let problems: [String] = RegressionExpect.wellFormed(failures, parts: PolarRegression.parts)
        #expect(problems.isEmpty, "problems: \(problems)")
    }

    /// Whether `failures` name `unique` (a second solving setting).
    static func namesUnique(_ failures: [RegressionFailure]) -> Bool {
        for failure in failures where failure.part == "unique" { return true }
        return false
    }

    /// The first catalog entry, in index order, and its first gate, in order, whose window widened by one radius unit
    /// on each side (lo − 1 … hi + 1, kept within 1 … 511) is named `unique`; the kind is "gate-<g>-widened". A
    /// widening the level's checks refuse is left out. Nil when no one-gate widening admits a second solving setting.
    static func gateWidening(_ entries: [Entry]) -> (entry: Entry, kind: String)? {
        for base in entries {
            for (index, gate) in base.level.gates.enumerated() {
                let lo: Int = max(Level.radiusRange.lowerBound, gate.lo - 1)
                let hi: Int = min(Level.radiusRange.upperBound, gate.hi + 1)
                if lo == gate.lo && hi == gate.hi { continue }
                var gates: [Level.Gate] = base.level.gates
                gates[index] = Level.Gate(spoke: gate.spoke, lo: lo, hi: hi)
                guard let level = try? Self.level(base.level, gates: gates, budget: base.level.budget) else {
                    continue
                }
                let altered: Entry = Self.entry(base, level: level, target: base.target, moves: base.moves,
                                                moveCount: base.moveCount)
                if Self.namesUnique(PolarRegression.check(entry: altered)) {
                    return (entry: altered, kind: "gate-\(index)-widened")
                }
            }
        }
        return nil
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
            check: { (entry: Entry) -> [RegressionFailure] in PolarRegression.check(entry: entry) })
        #expect(checked.levels == 20)
        #expect(checked.failures.isEmpty, "failures: \(RegressionExpect.texts(checked.failures))")
    }

    @Test func shippedCatalogDigestIsPinned() throws {
        let catalog: Curriculum = try Self.catalog()
        #expect(catalog.digest == PolarRegression.pinnedCurriculumDigest)
    }

    @Test func pinnedDigestAgreesWithCurriculumPinAndCatalog() throws {
        // The R03-G09-03 pin lives in PolarWaveglassCurriculumTests.
        let catalog: Curriculum = try Self.catalog()
        #expect(PolarRegression.pinnedCurriculumDigest.count == 64)
        #expect(PolarRegression.pinnedCurriculumDigest == PolarWaveglassCurriculumTests.pinnedDigest)
        #expect(PolarRegression.pinnedCurriculumDigest == catalog.digest)
    }

    @Test func partsAndCatalogItemAreTheContractNames() {
        #expect(PolarRegression.parts == ["witness", "budget", "fewest", "moves", "unique", "target", "digest"])
        #expect(PolarRegression.catalogItem == "catalog")
        #expect(PolarRegression.catalogItem == RegressionCheck.catalogItem)
    }

    @Test func everyWitnessSolvesTheDiskThroughThePlayInExactlyItsMoves() throws {
        let catalog: Curriculum = try Self.catalog()
        var solved: Int = 0
        for entry in catalog.entries {
            let id: String = entry.level.id
            #expect(entry.moveCount == entry.moves.count, "\(id): moveCount equals the moves")
            #expect(entry.moveCount <= entry.level.budget, "\(id): moves within the budget")
            let actions: [PolarWaveglassAction] = PolarWaveglassReplay.actions(
                for: PolarRegression.storedWitness(entry))
            #expect(actions.count == entry.moves.count + 1, "\(id): one action per move, then the commit")
            var play: PolarWaveglassPlay = PolarWaveglassPlay(level: entry.level)
            var tick: Int = 1
            var refused: Bool = false
            for action in actions {
                #expect(action.tick == tick, "\(id): action \(tick - 1) on tick \(tick)")
                if case .failure = play.apply(action) { refused = true }
                tick += 1
            }
            let solves: Bool = !refused && play.outcome == .solved && play.moves == entry.moveCount
                && play.setting == entry.target
            #expect(solves, "\(id): the witness solves the disk in exactly \(entry.moveCount) moves on the target")
            #expect(PolarRegression.replay(entry) == entry.target, "\(id): the checker's replay agrees")
            if solves { solved += 1 }
        }
        print("PROBE regression witness-replay solved=\(solved)/\(catalog.entries.count)")
        #expect(solved == Self.levelCount)
    }

    // MARK: Catalog alterations (FR-003, SC-002)

    @Test func untouchedPairHasNoFailures() throws {
        let failures: [RegressionFailure] = try Self.pairFailures(try Self.entry("pw-001"))
        #expect(failures.isEmpty, "failures: \(RegressionExpect.texts(failures))")
    }

    @Test func layoutAlterationIsNamed() throws {
        let entries: [Entry] = try Self.catalog().entries
        // One level's own check while searching; the pair check below proves no other level fails.
        guard let chosen = Self.gateWidening(entries) else {
            Issue.record("no one-gate window widening of the catalog admits a second solving setting")
            return
        }
        let id: String = chosen.entry.level.id
        let single: [RegressionFailure] = PolarRegression.check(entry: chosen.entry)
        let failures: [RegressionFailure] = try Self.pairFailures(chosen.entry)
        let parts: [String] = RegressionExpect.parts(failures, level: id)
        print("PROBE layout \(id) \(parts.joined(separator: ","))")
        print("PROBE layout-kind \(id) \(chosen.kind)")
        Self.expectWellFormed(failures)
        let texts: [String] = RegressionExpect.texts(failures)
        #expect(parts.contains("unique"), "\(id) \(chosen.kind) is named unique: \(texts)")
        #expect(failures.count == parts.count, "only \(id) fails: \(texts)")
        // The failure list is exactly the printed parts of the chosen level, as its own check names them.
        #expect(failures == RegressionExpect.expected(level: id, parts: parts), "failures: \(texts)")
        #expect(single == failures, "the level's own check agrees with the pair: \(RegressionExpect.texts(single))")
        // PIN after first run (agent B's prediction; the lead pins level, kind and parts from the PROBE lines).
        #expect(id == "pw-037", "the pinned layout level")
        #expect(chosen.kind == "gate-1-widened", "the pinned layout kind")
        #expect(parts == ["unique"], "the pinned layout parts: \(texts)")
    }

    @Test func budgetAlterationIsNamed() throws {
        // Counterexample 2 (research D2).
        let base: Entry = try Self.entry("pw-037")
        #expect(base.level.budget == 7)
        #expect(base.moveCount == 4)
        let level: Level = try Self.level(base.level, gates: base.level.gates, budget: 3)
        let altered: Entry = Self.entry(base, level: level, target: base.target, moves: base.moves,
                                        moveCount: base.moveCount)
        let failures: [RegressionFailure] = try Self.pairFailures(altered)
        Self.expectWellFormed(failures)
        #expect(RegressionExpect.texts(failures).contains("level pw-037 budget"),
                "failures: \(RegressionExpect.texts(failures))")
        // The play refuses the fourth step once three are spent, so the witness is named with the budget.
        #expect(failures == RegressionExpect.expected(level: "pw-037", parts: ["budget", "witness"]),
                "failures: \(RegressionExpect.texts(failures))")
    }

    @Test func witnessTargetAlterationIsNamed() throws {
        let base: Entry = try Self.entry("pw-001")
        #expect(base.target.twists == [0])
        var target: PolarSetting = base.target
        target.twists[0] = 1
        #expect(target != base.target)
        let altered: Entry = Self.entry(base, level: base.level, target: target, moves: base.moves,
                                        moveCount: base.moveCount)
        let failures: [RegressionFailure] = try Self.pairFailures(altered)
        Self.expectWellFormed(failures)
        // The replay still solves the disk, but on the shipped target, not the stored one: target and witness.
        #expect(failures == RegressionExpect.expected(level: "pw-001", parts: ["target", "witness"]),
                "failures: \(RegressionExpect.texts(failures))")
    }

    @Test func witnessMovesAlterationIsNamed() throws {
        let base: Entry = try Self.entry("pw-001")
        let twist: PolarVariable = PolarVariable(lens: 0, dial: .twist)
        var moves: [Move] = base.moves
        #expect(moves == [Move(variable: twist, direction: -1), Move(variable: twist, direction: -1)])
        if let first = moves.first {
            moves[0] = Move(variable: first.variable, direction: -first.direction)
        }
        #expect(moves != base.moves)
        let altered: Entry = Self.entry(base, level: base.level, target: base.target, moves: moves,
                                        moveCount: moves.count)
        let failures: [RegressionFailure] = try Self.pairFailures(altered)
        Self.expectWellFormed(failures)
        #expect(failures == RegressionExpect.expected(level: "pw-001", parts: ["moves", "witness"]),
                "failures: \(RegressionExpect.texts(failures))")
    }

    @Test func storedMoveCountOtherThanTheMovesIsNamed() throws {
        let base: Entry = try Self.entry("pw-001")
        #expect(base.moveCount == 2)
        let altered: Entry = Self.entry(base, level: base.level, target: base.target, moves: base.moves,
                                        moveCount: base.moves.count + 1)
        #expect(PolarRegression.replay(altered) == nil, "a count other than the moves is not replayed")
        let failures: [RegressionFailure] = try Self.pairFailures(altered)
        Self.expectWellFormed(failures)
        let named: [String] = RegressionExpect.parts(failures, level: "pw-001")
        #expect(named.contains("witness"), "failures: \(RegressionExpect.texts(failures))")
        // The re-solve's two moves also differ from the stored count of three: fewest joins the witness.
        #expect(failures == RegressionExpect.expected(level: "pw-001", parts: ["fewest", "witness"]),
                "failures: \(RegressionExpect.texts(failures))")
    }

    @Test func curriculumDigestAlterationIsNamed() throws {
        let copy: Curriculum = try Self.pair(try Self.entry("pw-001"))
        let problems: [String] = RegressionExpect.digestAlterationProblems(
            digest: copy.digest, parts: PolarRegression.parts,
            check: { (digest: String) -> [RegressionFailure] in
                PolarRegression.check(catalog: copy, digest: digest)
            })
        #expect(problems.isEmpty, "problems: \(problems)")
    }
}

/// The Polar Waveglass curriculum has the shape of the shared regression catalog (R03-G05-09 lift M4).
extension PolarCurriculum: RegressionCurriculum {}
