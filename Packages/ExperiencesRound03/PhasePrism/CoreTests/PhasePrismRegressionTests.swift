// PhasePrismRegressionTests — feature R03-G08-09 T-R03G0809-015 (agent B) (FR-R03G0809-001 … 003;
// SC-R03G0809-001, 002; counterexample 2; research D2, D3; analysis amendments M3, M5, L5; data-model.md
// §RegressionFailure; contracts/regression.md). Written before the code it proves.
// - The shipped catalog gives 0 failures, checked per band of 20 levels through the shared `RegressionExpect.band` so
//   each case stays under 10 s (`PROBE regression band=<b> levels=20 failures=<f>`, b = index / 20 with the 0-based
//   index); the pin equals the R03-G08-03 curriculum test's pin and the catalog's digest.
// - 100 of 100 stored witnesses, played through `PhasePrismPlay` as a player would (the actions of
//   `PhasePrismReplay.actions(for:)`: each stored `PrismMove` as `.phase(chamber:direction:tick:)` or
//   `.harmonic(packet:direction:tick:)` on ticks 1 … n, then `.commit(tick: n + 1)`), solve the crystal in exactly
//   their `moveCount` moves, within the budget, ending on the stored target.
// - The five catalog alteration kinds (level layout, budget, witness target, witness moves, curriculum digest) are
//   applied to an in-memory copy of two levels (the altered one and an untouched neighbour, `RegressionExpect.pair`)
//   checked against its own digest, so the altered level is named and no other level fails; the digest kind is the
//   untouched pair given a digest with its last hex digit changed (`RegressionExpect.digestAlterationProblems`):
//   exactly `level catalog digest`.
// - Level layout (research D2, amendment M5): trap 0 removed from the catalog entries in index order; the first whose
//   failures name `unique` (a second solving setting) is used. If no one-trap removal does, the fallback widens one
//   packet's `allowed` harmonics by one value (the smallest of 1 … 4 not yet allowed), entries in index order and
//   packets in order. The choice and its parts are printed as `PROBE regression layout level=<id> parts=<p,…>` (and
//   the kind as `PROBE regression layout-kind level=<id> kind=<kind>`), so they are pinned from the first run in
//   `pinnedLayout` and research D2, never a superset guessed in advance. Why it must fail: a removed trap or a newly
//   allowed harmonic is one constraint fewer, so the stored target still solves and, for the chosen entry, another
//   setting does too (`unique`); a nearer one may also change the fewest moves (`fewest`, `moves`, `target`).
// - Counterexample 2: pp-037's budget lowered from 7 to 3, below its move count 4, gives `level pp-037 budget`; the
//   play then refuses the fourth move (the budget is spent), so `witness` is named with it, and nothing else.
// - A stored `moveCount` other than the move list's length (pp-001: 1 → 2) gives `witness` (the replay is not run);
//   the re-solve's single move then also differs from the stored count, so `fewest` joins it, and nothing else.
// Why the other alterations must fail: pp-001's target with chamber 0's phase changed 2 → 3 is neither the replay's
// final setting nor the solver's unique target (`target` and `witness`); pp-001's one stored move `chamber.0` +1
// flipped to −1 differs from the solver's move list (`moves`) and the replay ends two quarter turns from the only
// solving setting, so the commit does not solve (`witness`).
// Explicit types, plain loops; plain `catch` on typed throws; no clock, no random source.
import Testing
import VisualCoreExperience
import VisualCoreMath
import VisualCoreTestSupport
@testable import PhasePrismCore

@Suite struct PhasePrismRegressionTests {
    typealias Curriculum = PrismCurriculum
    typealias Entry = PrismCurriculumEntry
    typealias Level = PhasePrismLevel

    /// The level count of the shipped catalog.
    static let levelCount: Int = 100

    /// The layout alteration the first run chose and the parts it named (research D2), pinned from the first run's
    /// `PROBE regression layout` lines on 2026-12-11: pp-021 with trap 0 removed names fewest, moves, target, unique.
    static let pinnedLayout: (level: String, kind: String, parts: [String])? =
        (level: "pp-021", kind: "trap-removed-0", parts: ["fewest", "moves", "target", "unique"])

    // MARK: Shared values

    /// The bundled catalog, loaded once per process.
    static let loaded: Result<Curriculum, PrismCurriculumError> = loadCatalog()

    /// Loads the bundled catalog.
    static func loadCatalog() -> Result<Curriculum, PrismCurriculumError> {
        do throws(PrismCurriculumError) {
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
        throw PrismCurriculumError.resource
    }

    /// `base` with `level`, `target`, `moves` and `moveCount` replaced; every other field kept.
    static func entry(_ base: Entry, level: Level, target: PrismSetting, moves: [PrismMove],
                      moveCount: Int) -> Entry {
        Entry(index: base.index, band: base.band, level: level, target: target, moves: moves, moveCount: moveCount,
              changedVariables: base.changedVariables, solutionCount: base.solutionCount, contrast: base.contrast,
              idea: base.idea, note: base.note, palette: base.palette, variety: base.variety)
    }

    /// `base` rebuilt through the checked initializer with `packets`, `traps` and `budget` replaced.
    static func level(_ base: Level, packets: [PrismPacket], traps: [PrismFacet], budget: Int) throws -> Level {
        try Level(id: base.id, lanes: base.lanes, layers: base.layers, chambers: base.chambers, packets: packets,
                  traps: traps, budget: budget, certifiedImpossible: base.certifiedImpossible, version: base.version)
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
        return PrismRegression.check(catalog: copy, digest: copy.digest)
    }

    /// Checks the shape every failure list must have: sorted, each text "level <level> <part>", parts known.
    static func expectWellFormed(_ failures: [RegressionFailure]) {
        let problems: [String] = RegressionExpect.wellFormed(failures, parts: PrismRegression.parts)
        #expect(problems.isEmpty, "problems: \(problems)")
    }

    /// Whether `failures` name `unique` (a second solving setting).
    static func namesUnique(_ failures: [RegressionFailure]) -> Bool {
        for failure in failures where failure.part == "unique" { return true }
        return false
    }

    /// The first catalog entry, in index order, whose level with trap 0 removed is named `unique`; the kind is
    /// "trap-removed-0". Nil when no one-trap removal admits a second solving setting.
    static func trapRemoval(_ entries: [Entry]) -> (entry: Entry, kind: String)? {
        for base in entries where !base.level.traps.isEmpty {
            var traps: [PrismFacet] = base.level.traps
            traps.remove(at: 0)
            guard let level = try? Self.level(base.level, packets: base.level.packets, traps: traps,
                                              budget: base.level.budget) else { continue }
            let altered: Entry = Self.entry(base, level: level, target: base.target, moves: base.moves,
                                            moveCount: base.moveCount)
            if Self.namesUnique(PrismRegression.check(entry: altered)) {
                return (entry: altered, kind: "trap-removed-0")
            }
        }
        return nil
    }

    /// The fallback (amendment M5): the first entry, in index order, and its first packet, in order, whose `allowed`
    /// harmonics widened by the smallest value of 1 … 4 not yet allowed (kept sorted) is named `unique`; the kind is
    /// "allowed-widened-<packet>". A widening the level's checks refuse (too many settings) is left out.
    static func allowedWidening(_ entries: [Entry]) -> (entry: Entry, kind: String)? {
        for base in entries {
            for (index, packet) in base.level.packets.enumerated() {
                var added: Int? = nil
                for value in 1...4 where added == nil && !packet.allowed.contains(value) { added = value }
                guard let value = added else { continue }
                var allowed: [Int] = packet.allowed
                allowed.append(value)
                allowed.sort()
                var packets: [PrismPacket] = base.level.packets
                packets[index] = PrismPacket(source: packet.source, harmonic: packet.harmonic, allowed: allowed,
                                             beads: packet.beads)
                guard let level = try? Self.level(base.level, packets: packets, traps: base.level.traps,
                                                  budget: base.level.budget) else { continue }
                let altered: Entry = Self.entry(base, level: level, target: base.target, moves: base.moves,
                                                moveCount: base.moveCount)
                if Self.namesUnique(PrismRegression.check(entry: altered)) {
                    return (entry: altered, kind: "allowed-widened-\(index)")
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
            check: { (entry: Entry) -> [RegressionFailure] in PrismRegression.check(entry: entry) })
        #expect(checked.levels == 20)
        #expect(checked.failures.isEmpty, "failures: \(RegressionExpect.texts(checked.failures))")
    }

    @Test func shippedCatalogDigestIsPinned() throws {
        let catalog: Curriculum = try Self.catalog()
        #expect(catalog.digest == PrismRegression.pinnedCurriculumDigest)
    }

    @Test func pinnedDigestAgreesWithCurriculumPinAndCatalog() throws {
        // The R03-G08-03 pin lives in PhasePrismCurriculumTests.
        let catalog: Curriculum = try Self.catalog()
        #expect(PrismRegression.pinnedCurriculumDigest.count == 64)
        #expect(PrismRegression.pinnedCurriculumDigest == PhasePrismCurriculumTests.pinnedDigest)
        #expect(PrismRegression.pinnedCurriculumDigest == catalog.digest)
    }

    @Test func partsAndCatalogItemAreTheContractNames() {
        #expect(PrismRegression.parts == ["witness", "budget", "fewest", "moves", "unique", "target", "digest"])
        #expect(PrismRegression.catalogItem == "catalog")
        #expect(PrismRegression.catalogItem == RegressionCheck.catalogItem)
    }

    @Test func everyWitnessSolvesTheCrystalThroughThePlayInExactlyItsMoves() throws {
        let catalog: Curriculum = try Self.catalog()
        var solved: Int = 0
        for entry in catalog.entries {
            let id: String = entry.level.id
            #expect(entry.moveCount == entry.moves.count, "\(id): moveCount equals the moves")
            #expect(entry.moveCount <= entry.level.budget, "\(id): moves within the budget")
            let witness: PrismWitness = PrismWitness(
                target: entry.target, moves: entry.moves, changedVariables: entry.changedVariables,
                solutionCount: entry.solutionCount, work: 0, contrast: entry.contrast, certificate: nil,
                contradictsFlag: false)
            let actions: [PhasePrismAction] = PhasePrismReplay.actions(for: witness)
            #expect(actions.count == entry.moves.count + 1, "\(id): one action per move, then the commit")
            var play: PhasePrismPlay = PhasePrismPlay(level: entry.level)
            var tick: Int = 1
            var refused: Bool = false
            for action in actions {
                #expect(action.tick == tick, "\(id): action \(tick - 1) on tick \(tick)")
                if case .failure = play.apply(action) { refused = true }
                tick += 1
            }
            let solves: Bool = !refused && play.state.outcome == .solved
                && play.state.moves == entry.moveCount && play.state.setting == entry.target
            #expect(solves, "\(id): the witness solves the crystal in exactly \(entry.moveCount) moves on the target")
            #expect(PrismRegression.replay(entry) == entry.target, "\(id): the checker's replay agrees")
            if solves { solved += 1 }
        }
        #expect(solved == Self.levelCount)
    }

    // MARK: Catalog alterations (FR-003, SC-002)

    @Test func untouchedPairHasNoFailures() throws {
        let failures: [RegressionFailure] = try Self.pairFailures(try Self.entry("pp-001"))
        #expect(failures.isEmpty, "failures: \(RegressionExpect.texts(failures))")
    }

    @Test func layoutAlterationIsNamed() throws {
        let entries: [Entry] = try Self.catalog().entries
        // One level's own check while searching; the pair check below proves no other level fails.
        var found: (entry: Entry, kind: String)? = Self.trapRemoval(entries)
        if found == nil { found = Self.allowedWidening(entries) }
        guard let chosen = found else {
            Issue.record("no trap removal and no allowed widening of the catalog admits a second solving setting")
            return
        }
        let id: String = chosen.entry.level.id
        let single: [RegressionFailure] = PrismRegression.check(entry: chosen.entry)
        let failures: [RegressionFailure] = try Self.pairFailures(chosen.entry)
        let named: [String] = RegressionExpect.parts(failures, level: id)
        print("PROBE regression layout level=\(id) parts=\(named.joined(separator: ","))")
        print("PROBE regression layout-kind level=\(id) kind=\(chosen.kind)")
        Self.expectWellFormed(failures)
        let texts: [String] = RegressionExpect.texts(failures)
        #expect(named.contains("unique"), "\(id) \(chosen.kind) is named unique: \(texts)")
        #expect(failures.count == named.count, "only \(id) fails: \(texts)")
        // The failure list is exactly the printed parts of the chosen level, as its own check names them.
        #expect(failures == RegressionExpect.expected(level: id, parts: named), "failures: \(texts)")
        #expect(single == failures, "the level's own check agrees with the pair: \(RegressionExpect.texts(single))")
        if let pinned = Self.pinnedLayout {
            #expect(id == pinned.level, "the pinned layout level")
            #expect(chosen.kind == pinned.kind, "the pinned layout kind")
            #expect(failures == RegressionExpect.expected(level: pinned.level, parts: pinned.parts),
                    "the pinned layout parts: \(texts)")
        }
    }

    @Test func budgetAlterationIsNamed() throws {
        // Counterexample 2 (research D2).
        let base: Entry = try Self.entry("pp-037")
        #expect(base.level.budget == 7)
        #expect(base.moveCount == 4)
        let level: Level = try Self.level(base.level, packets: base.level.packets, traps: base.level.traps, budget: 3)
        let altered: Entry = Self.entry(base, level: level, target: base.target, moves: base.moves,
                                        moveCount: base.moveCount)
        let failures: [RegressionFailure] = try Self.pairFailures(altered)
        Self.expectWellFormed(failures)
        #expect(RegressionExpect.texts(failures).contains("level pp-037 budget"),
                "failures: \(RegressionExpect.texts(failures))")
        // The play refuses the fourth move once three are spent, so the witness is named with the budget.
        #expect(failures == RegressionExpect.expected(level: "pp-037", parts: ["budget", "witness"]),
                "failures: \(RegressionExpect.texts(failures))")
    }

    @Test func witnessTargetAlterationIsNamed() throws {
        let base: Entry = try Self.entry("pp-001")
        #expect(base.target.phases == [2])
        var target: PrismSetting = base.target
        target.phases[0] = 3
        #expect(target != base.target)
        let altered: Entry = Self.entry(base, level: base.level, target: target, moves: base.moves,
                                        moveCount: base.moveCount)
        let failures: [RegressionFailure] = try Self.pairFailures(altered)
        Self.expectWellFormed(failures)
        // The replay still solves the crystal, but on the shipped target, not the stored one: target and witness.
        #expect(failures == RegressionExpect.expected(level: "pp-001", parts: ["target", "witness"]),
                "failures: \(RegressionExpect.texts(failures))")
    }

    @Test func witnessMovesAlterationIsNamed() throws {
        let base: Entry = try Self.entry("pp-001")
        var moves: [PrismMove] = base.moves
        #expect(moves == [PrismMove(variable: .chamber(0), direction: 1)])
        if let first = moves.first {
            moves[0] = PrismMove(variable: first.variable, direction: -first.direction)
        }
        #expect(moves != base.moves)
        let altered: Entry = Self.entry(base, level: base.level, target: base.target, moves: moves,
                                        moveCount: moves.count)
        let failures: [RegressionFailure] = try Self.pairFailures(altered)
        Self.expectWellFormed(failures)
        #expect(failures == RegressionExpect.expected(level: "pp-001", parts: ["moves", "witness"]),
                "failures: \(RegressionExpect.texts(failures))")
    }

    @Test func storedMoveCountOtherThanTheMovesIsNamed() throws {
        let base: Entry = try Self.entry("pp-001")
        #expect(base.moveCount == 1)
        let altered: Entry = Self.entry(base, level: base.level, target: base.target, moves: base.moves,
                                        moveCount: base.moves.count + 1)
        #expect(PrismRegression.replay(altered) == nil, "a count other than the moves is not replayed")
        let failures: [RegressionFailure] = try Self.pairFailures(altered)
        Self.expectWellFormed(failures)
        let named: [String] = RegressionExpect.parts(failures, level: "pp-001")
        #expect(named.contains("witness"), "failures: \(RegressionExpect.texts(failures))")
        // The re-solve's one move also differs from the stored count of two: fewest joins the witness.
        #expect(failures == RegressionExpect.expected(level: "pp-001", parts: ["fewest", "witness"]),
                "failures: \(RegressionExpect.texts(failures))")
    }

    @Test func storedMoveOnALockedHarmonicIsNamed() throws {
        // Spec §Edge cases: a stored move on a locked harmonic fails the witness; only that level fails.
        let base: Entry = try Self.entry("pp-001")
        #expect(base.level.packets.first?.allowed == [1], "pp-001's one packet has a single allowed harmonic")
        let moves: [PrismMove] = [PrismMove(variable: .harmonic(packet: 0), direction: 1)]
        let altered: Entry = Self.entry(base, level: base.level, target: base.target, moves: moves,
                                        moveCount: moves.count)
        let failures: [RegressionFailure] = try Self.pairFailures(altered)
        Self.expectWellFormed(failures)
        print("PROBE locked-move-alteration \(RegressionExpect.texts(failures))")
        #expect(RegressionExpect.parts(failures, level: "pp-001").contains("witness"),
                "failures: \(RegressionExpect.texts(failures))")
        #expect(failures == RegressionExpect.expected(level: "pp-001", parts: Self.pinnedLockedMove),
                "failures: \(RegressionExpect.texts(failures))")
    }

    @Test func levelMarkedCertifiedImpossibleIsNamed() throws {
        // Spec §Edge cases: none of the 100 is certified impossible; one that became so fails by level only.
        let base: Entry = try Self.entry("pp-001")
        #expect(base.level.certifiedImpossible == false)
        let level: Level = try Level(id: base.level.id, lanes: base.level.lanes, layers: base.level.layers,
                                     chambers: base.level.chambers, packets: base.level.packets,
                                     traps: base.level.traps, budget: base.level.budget,
                                     certifiedImpossible: true, version: base.level.version)
        let altered: Entry = Self.entry(base, level: level, target: base.target, moves: base.moves,
                                        moveCount: base.moveCount)
        let failures: [RegressionFailure] = try Self.pairFailures(altered)
        Self.expectWellFormed(failures)
        print("PROBE impossible-alteration \(RegressionExpect.texts(failures))")
        #expect(!failures.isEmpty, "a level marked impossible is never accepted")
        #expect(failures == RegressionExpect.expected(level: "pp-001", parts: Self.pinnedImpossible),
                "failures: \(RegressionExpect.texts(failures))")
    }

    /// The parts named for the two spec edge cases, pinned from the first run (R03-G08-09 T-046).
    static let pinnedLockedMove: [String] = ["moves", "witness"]
    static let pinnedImpossible: [String] = ["witness"]

    @Test func curriculumDigestAlterationIsNamed() throws {
        let copy: Curriculum = try Self.pair(try Self.entry("pp-001"))
        let problems: [String] = RegressionExpect.digestAlterationProblems(
            digest: copy.digest, parts: PrismRegression.parts,
            check: { (digest: String) -> [RegressionFailure] in
                PrismRegression.check(catalog: copy, digest: digest)
            })
        #expect(problems.isEmpty, "problems: \(problems)")
    }
}

/// The Phase Prism curriculum has the shape of the shared regression catalog (R03-G05-09 lift M4).
extension PrismCurriculum: RegressionCurriculum {}
