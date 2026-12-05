// ColorAlchemySpiresRegressionTests — feature R03-G05-09 T-R03G0509-012 (agent A) (FR-R03G0509-001 … 003;
// SC-R03G0509-001, 002; counterexample 2; research D2, D3; analysis amendment A1; data-model.md §RegressionFailure;
// contracts/regression.md). Written before the code it proves.
// - The shipped catalog gives 0 failures, checked per band of 20 levels through the shared `RegressionExpect.band` so
//   each case stays under 10 s (`PROBE regression band=<b> levels=20 failures=<f>`); the pin equals the R03-G05-03
//   curriculum test's pin and the catalog's digest.
// - 100 of 100 stored witnesses, played through `ColorAlchemySpiresPlay` as a player would (a place `[cell, kind]` as
//   `.place(cell:kind:tick:)`, a lift `[cell, -1]` as `.lift(cell:tick:)`, at ticks 0, 1, 2, …, then `commit`), solve
//   in exactly their `moveCount` moves, within the budget, ending on the stored target.
// - The five catalog alteration kinds (level layout, budget, witness target, witness moves, curriculum digest) are
//   applied to an in-memory copy of two levels (the altered one and an untouched neighbour, `RegressionExpect.pair`)
//   checked against its own digest, so the altered level is named and no other level fails; the digest kind is the
//   untouched pair given a digest with its last hex digit changed (`RegressionExpect.digestAlterationProblems`):
//   exactly `level catalog digest`.
// - Level layout (research D2): a fixed list of alterations on the levels of bands 2 and 3 in index order (each rock
//   turned into an empty plinth, then each fixed spire turned into a plinth holding its discs, then each beam's target
//   hue moved one step); the first whose failures are non-empty is used and printed as
//   `PROBE geometry-alteration <level> <kind>`, so the choice is pinned by the run, not guessed.
// - Counterexample 2 (A1): cas-037's budget lowered from 6 below its move count 3 (to 2) gives `level cas-037 budget`;
//   the play then refuses the third move (budget exhausted), so `witness` is named with it, and nothing else.
// Why each alteration must fail: a new plinth or a moved beam target changes the solving space, so a second solving
// stacking, a shorter one or none appears (`unique`, `fewest`, `moves`, `target` or `witness`); a target whose top
// disc differs is neither the replay's final stacks nor the solver's unique target (`target` and `witness`, the
// replay ending elsewhere than the stored target); a stored place with another kind differs from the solver's move
// list (`moves`) and the replay no longer ends solved on the stored target (`witness`).
// Explicit types, plain loops; no clock, no random source.
import Testing
import VisualCoreExperience
import VisualCoreMath
import VisualCoreTestSupport
@testable import ColorAlchemySpiresCore

@Suite struct ColorAlchemySpiresRegressionTests {
    typealias Curriculum = SpireCurriculum
    typealias Entry = SpireCurriculumEntry
    typealias Level = ColorAlchemySpiresLevel

    /// The level count of the shipped catalog.
    static let levelCount: Int = 100
    /// The catalog indices the layout search walks (bands 2 and 3: the rock idea from index 21, fixed spires from
    /// index 40), in index order, so the search stays bounded.
    static let geometryLevels: Range<Int> = 20..<60

    // MARK: Shared values

    /// The bundled catalog, loaded once per process.
    static let loaded: Result<Curriculum, SpireCurriculumError> = loadCatalog()

    /// Loads the bundled catalog.
    static func loadCatalog() -> Result<Curriculum, SpireCurriculumError> {
        do throws(SpireCurriculumError) {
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
        throw SpireCurriculumError.resource
    }

    /// `base` with `level`, `target` and `moves` replaced (moveCount = moves.count); every other field kept.
    static func entry(_ base: Entry, level: Level, target: SpireStacks, moves: [SpireMove]) -> Entry {
        Entry(index: base.index, band: base.band, level: level, target: target, moves: moves, moveCount: moves.count,
              changedPlinths: base.changedPlinths, solvingStackings: base.solvingStackings, contrast: base.contrast,
              idea: base.idea, note: base.note, palette: base.palette, variety: base.variety)
    }

    /// `base` rebuilt through the checked initializer with `cells`, `beams` and `budget` replaced.
    static func level(_ base: Level, cells: [SpireCell], beams: [SpireBeam], budget: Int) throws -> Level {
        try Level(id: base.id, rows: base.rows, columns: base.columns, heights: base.heights, cells: cells,
                  tray: base.tray, beams: beams, budget: budget, hold: base.hold,
                  certifiedImpossible: base.certifiedImpossible, schema: base.schema)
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
        return SpireRegression.check(catalog: copy, digest: copy.digest)
    }

    /// Checks the shape every failure list must have: sorted, each text "level <level> <part>", parts known.
    static func expectWellFormed(_ failures: [RegressionFailure]) {
        let problems: [String] = RegressionExpect.wellFormed(failures, parts: SpireRegression.parts)
        #expect(problems.isEmpty, "problems: \(problems)")
    }

    /// The layout alterations of `base` in research D2's fixed order: each rock turned into an empty plinth, each
    /// fixed spire turned into a plinth holding its discs, each beam's target hue moved one step; with a kind name.
    /// An alteration the level's checks refuse is left out.
    static func geometryAlterations(_ base: Level) -> [(kind: String, level: Level)] {
        var result: [(kind: String, level: Level)] = []
        for (index, cell) in base.cells.enumerated() where cell.kind == .rock {
            var cells: [SpireCell] = base.cells
            cells[index] = SpireCell(kind: .plinth, stack: [])
            if let level = try? Self.level(base, cells: cells, beams: base.beams, budget: base.budget) {
                result.append((kind: "rock-to-plinth-\(index)", level: level))
            }
        }
        for (index, cell) in base.cells.enumerated() where cell.kind == .fixed {
            var cells: [SpireCell] = base.cells
            cells[index] = SpireCell(kind: .plinth, stack: cell.stack)
            if let level = try? Self.level(base, cells: cells, beams: base.beams, budget: base.budget) {
                result.append((kind: "fixed-to-plinth-\(index)", level: level))
            }
        }
        for (index, beam) in base.beams.enumerated() {
            var beams: [SpireBeam] = base.beams
            beams[index] = SpireBeam(axis: beam.axis, index: beam.index, height: beam.height, source: beam.source,
                                     target: HueStep(wrapping: beam.target.rawValue + 1))
            if let level = try? Self.level(base, cells: base.cells, beams: beams, budget: base.budget) {
                result.append((kind: "beam-target-\(index)", level: level))
            }
        }
        return result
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
            check: { (entry: Entry) -> [RegressionFailure] in SpireRegression.check(entry: entry) })
        #expect(checked.levels == 20)
        #expect(checked.failures.isEmpty, "failures: \(RegressionExpect.texts(checked.failures))")
    }

    @Test func shippedCatalogDigestIsPinned() throws {
        let catalog: Curriculum = try Self.catalog()
        #expect(catalog.digest == SpireRegression.pinnedCurriculumDigest)
    }

    @Test func pinnedDigestAgreesWithCurriculumPinAndCatalog() throws {
        // The R03-G05-03 pin lives in ColorAlchemySpiresCurriculumTests.
        let catalog: Curriculum = try Self.catalog()
        #expect(SpireRegression.pinnedCurriculumDigest.count == 64)
        #expect(SpireRegression.pinnedCurriculumDigest == ColorAlchemySpiresCurriculumTests.pinnedDigest)
        #expect(SpireRegression.pinnedCurriculumDigest == catalog.digest)
    }

    @Test func partsAndCatalogItemAreTheContractNames() {
        #expect(SpireRegression.parts == ["witness", "budget", "fewest", "moves", "unique", "target", "digest"])
        #expect(SpireRegression.catalogItem == "catalog")
        #expect(SpireRegression.catalogItem == RegressionCheck.catalogItem)
    }

    @Test func everyWitnessSolvesThroughThePlayInExactlyItsMoves() throws {
        let catalog: Curriculum = try Self.catalog()
        var solved: Int = 0
        for entry in catalog.entries {
            let id: String = entry.level.id
            #expect(entry.moveCount == entry.moves.count, "\(id): moveCount equals the moves")
            #expect(entry.moveCount <= entry.level.budget, "\(id): moves within the budget")
            var play: ColorAlchemySpiresPlay = ColorAlchemySpiresPlay(level: entry.level)
            var tick: Int = 0
            var refused: Bool = false
            for move in entry.moves {
                let action: ColorAlchemySpiresAction
                switch move {
                case .place(let cell, let kind): action = .place(cell: cell, kind: kind, tick: tick)
                case .lift(let cell): action = .lift(cell: cell, tick: tick)
                }
                if case .failure = play.apply(action) { refused = true }
                tick += 1
            }
            if case .failure = play.apply(.commit(tick: tick)) { refused = true }
            let solves: Bool = !refused && play.state.status == .solved
                && play.state.movesSpent == entry.moveCount && play.state.stacks == entry.target
            #expect(solves, "\(id): the witness solves in exactly \(entry.moveCount) moves on the target")
            #expect(SpireRegression.replay(entry) == entry.target, "\(id): the checker's replay agrees")
            if solves { solved += 1 }
        }
        #expect(solved == Self.levelCount)
    }

    // MARK: Catalog alterations (FR-003, SC-002)

    @Test func untouchedPairHasNoFailures() throws {
        let failures: [RegressionFailure] = try Self.pairFailures(try Self.entry("cas-001"))
        #expect(failures.isEmpty, "failures: \(RegressionExpect.texts(failures))")
    }

    @Test func geometryAlterationIsNamed() throws {
        let allowed: Set<String> = ["witness", "fewest", "moves", "unique", "target"]
        let entries: [Entry] = try Self.catalog().entries
        var chosen: (entry: Entry, kind: String)? = nil
        for base in entries where Self.geometryLevels.contains(base.index) && chosen == nil {
            for alteration in Self.geometryAlterations(base.level) where chosen == nil {
                let altered: Entry = Self.entry(base, level: alteration.level, target: base.target,
                                                moves: base.moves)
                // One level's own check while searching; the pair check below proves no other level fails.
                if !SpireRegression.check(entry: altered).isEmpty { chosen = (entry: altered, kind: alteration.kind) }
            }
        }
        guard let chosen else {
            Issue.record("no layout alteration of catalog indices \(Self.geometryLevels) was detected")
            return
        }
        let id: String = chosen.entry.level.id
        print("PROBE geometry-alteration \(id) \(chosen.kind)")
        let failures: [RegressionFailure] = try Self.pairFailures(chosen.entry)
        Self.expectWellFormed(failures)
        let named: [String] = RegressionExpect.parts(failures, level: id)
        let texts: [String] = RegressionExpect.texts(failures)
        #expect(!named.isEmpty, "\(id) \(chosen.kind) is named: \(texts)")
        #expect(failures.count == named.count, "only \(id) fails: \(texts)")
        for part in named {
            #expect(allowed.contains(part), "\(id) \(chosen.kind): unexpected part \(part)")
        }
    }

    @Test func budgetAlterationIsNamed() throws {
        // Counterexample 2 (research D2, amendment A1).
        let base: Entry = try Self.entry("cas-037")
        #expect(base.level.budget == 6)
        #expect(base.moveCount == 3)
        let level: Level = try Self.level(base.level, cells: base.level.cells, beams: base.level.beams, budget: 2)
        let altered: Entry = Self.entry(base, level: level, target: base.target, moves: base.moves)
        let failures: [RegressionFailure] = try Self.pairFailures(altered)
        Self.expectWellFormed(failures)
        #expect(RegressionExpect.texts(failures).contains("level cas-037 budget"),
                "failures: \(RegressionExpect.texts(failures))")
        // The play refuses the third move once two are spent, so the witness is named with the budget.
        #expect(failures == RegressionExpect.expected(level: "cas-037", parts: ["budget", "witness"]),
                "failures: \(RegressionExpect.texts(failures))")
    }

    @Test func witnessTargetAlterationIsNamed() throws {
        let base: Entry = try Self.entry("cas-001")
        #expect(base.level.tray.count >= 2)
        var cells: [[Int]] = base.target.cells
        var changed: Bool = false
        for (index, cell) in base.level.cells.enumerated() where !changed && cell.kind == .plinth {
            guard let top = cells[index].last else { continue }
            cells[index][cells[index].count - 1] = (top + 1) % base.level.tray.count
            changed = true
        }
        let target: SpireStacks = SpireStacks(cells: cells)
        #expect(changed)
        #expect(target != base.target)
        let altered: Entry = Self.entry(base, level: base.level, target: target, moves: base.moves)
        let failures: [RegressionFailure] = try Self.pairFailures(altered)
        Self.expectWellFormed(failures)
        // The replay still solves, but on the shipped target, not the stored one: target and witness.
        #expect(failures == RegressionExpect.expected(level: "cas-001", parts: ["target", "witness"]),
                "failures: \(RegressionExpect.texts(failures))")
    }

    @Test func witnessMovesAlterationIsNamed() throws {
        let base: Entry = try Self.entry("cas-001")
        var moves: [SpireMove] = base.moves
        var changed: Bool = false
        for index in 0..<moves.count where !changed {
            if case .place(let cell, let kind) = moves[index] {
                moves[index] = .place(cell: cell, kind: (kind + 1) % base.level.tray.count)
                changed = true
            }
        }
        #expect(changed)
        #expect(moves != base.moves)
        let altered: Entry = Self.entry(base, level: base.level, target: base.target, moves: moves)
        let failures: [RegressionFailure] = try Self.pairFailures(altered)
        Self.expectWellFormed(failures)
        let named: [String] = RegressionExpect.parts(failures, level: "cas-001")
        #expect(named.contains("moves"), "failures: \(RegressionExpect.texts(failures))")
        #expect(named.contains("witness"), "failures: \(RegressionExpect.texts(failures))")
        #expect(failures.count == named.count, "only cas-001 fails: \(RegressionExpect.texts(failures))")
        for part in named {
            #expect(["witness", "moves", "target"].contains(part), "unexpected part \(part)")
        }
    }

    @Test func curriculumDigestAlterationIsNamed() throws {
        let copy: Curriculum = try Self.pair(try Self.entry("cas-001"))
        let problems: [String] = RegressionExpect.digestAlterationProblems(
            digest: copy.digest, parts: SpireRegression.parts,
            check: { (digest: String) -> [RegressionFailure] in SpireRegression.check(catalog: copy, digest: digest) })
        #expect(problems.isEmpty, "problems: \(problems)")
    }
}

/// The Spires curriculum has the shape of the shared regression catalog (R03-G05-09 lift M4).
extension SpireCurriculum: RegressionCurriculum {}
