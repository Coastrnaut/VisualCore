// StarlightSurveyorsCatalogTests — feature 542 (R02-G25-02) T-R02G2502-007 (FR-R02G2502-001 … 009; SC-R02G2502-001,
// 003 … 007; clarifications Q4, Q5; research R4, R8), on the rule kernel of feature 541 (R02-G25-01), modelled on
// CrystalQuarryCatalogTests (feature 532). The 100-level catalog (`StarlightSurveyorsCatalog.levels()`, each level
// generated after the one before it — the neighbour rule's input — and built once per process, a shared cost measured
// in research R4 at 4.1 … 4.9 s, never asserted): manifest shape (20 levels per band), the pinned catalog digest over
// the 100 fingerprints, R02-F24's standard progression rule on the witness lengths in manifest order (3, 4, 5, 6, 7 by
// band) and non-decreasing band means, no two consecutive levels with the same sky
// (`StarlightSurveyorsGenerator.sameSky`) or fingerprint (the neighbour rule); in 20 groups of 5 levels: each level
// regenerated from its entry and its previous level equal to the cached one (the catalog built a second time, split),
// every witness replayed to a win through the play within its budget, its minimality proof (the solver's counts at
// every depth below the plan, a fresh solver run one depth short finding nothing, the nearest miss replayed through
// the puzzle contract and failing as stored, the work within the bound), the witness file
// docs/games/starlight-surveyors/levels/NNN.witness.json equal byte for byte to the regenerated
// `StarlightSurveyorsWitness(generated:).encoded()` and decoded with full re-verification; the named invariant tests
// `testStarlightSurveyorsContentBoundary` (INV-06, in the 20 groups: every level has a witness that replays to a win
// within its budget and its difficulty equals a fresh solver run's work; neighbouring input, seed 2_542 + group: a
// seeded level of the group with its budget one lower wins exactly when the plan leaves budget over, with its budget
// one below the witness length refuses the last turn or zoom `budget` and has no solver plan, and its witness with the
// edited level is refused `r02-g25.witness` or `r02-g25.malformed`) and `testStarlightSurveyorsNoveltyBoundary`
// (INV-12: every witness is turns of the level's turnable gimbals, zooms within its list, one lock per checkpoint and
// exactly one closing commit, and removing any one turn or zoom makes the commit fail; neighbouring input, seed 2_547:
// dropping one seeded turn or zoom, or one seeded lock, of a seeded witness never wins). The files are written only
// when STARLIGHT_SURVEYORS_WRITE_WITNESSES=1 is set (`swift test --no-parallel`). Explicit types and plain loops (CI
// type-check rule); each test's own work is short (measured locally, not asserted); no wall-clock asserts.
import Foundation
import Testing
import VisualCoreSimulation
@testable import StarlightSurveyorsCore

/// The repository root, found from this file (five levels up: the file, CoreTests, StarlightSurveyors, the package,
/// Packages).
private let repositoryRoot: URL = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    .deletingLastPathComponent().deletingLastPathComponent()

/// The repository's witness directory, docs/games/starlight-surveyors/levels.
private let witnessDirectory: URL = repositoryRoot
    .appendingPathComponent("docs/games/starlight-surveyors/levels", isDirectory: true)

/// The generated catalog and its witnesses in manifest order, built once per process (lazily, thread-safe).
private let catalogPairs: Result<[CatalogPair], StarlightSurveyorsError> = Result {
    () throws(StarlightSurveyorsError) -> [CatalogPair] in
    var pairs: [CatalogPair] = []
    for generated in try StarlightSurveyorsCatalog.levels() {
        pairs.append(CatalogPair(generated: generated, witness: StarlightSurveyorsWitness(generated: generated)))
    }
    return pairs
}

/// One catalog level with the witness regenerated from it.
private struct CatalogPair: Sendable {
    /// The generated level with its certificate.
    let generated: StarlightSurveyorsGeneratedLevel
    /// `StarlightSurveyorsWitness(generated:)` of ``generated``.
    let witness: StarlightSurveyorsWitness
}

/// The 100 catalog pairs in manifest order.
private func pairs() throws -> [CatalogPair] { try catalogPairs.get() }

/// The five catalog pairs of group `group` (levels 5·group + 1 … 5·group + 5).
private func groupPairs(_ group: Int) throws -> [CatalogPair] {
    let all: [CatalogPair] = try pairs()
    return Array(all[(5 * group)..<(5 * group + 5)])
}

/// The outcome of a play: every event and action accepted, or the first refusal.
private enum Outcome {
    /// Every event and action was accepted; the play after the last one.
    case played(StarlightSurveyorsPlay)
    /// An event or action was refused with this error.
    case refused(StarlightSurveyorsError)
}

/// A fresh play of `level`, begun and past its tutorial, with `actions` applied, each naming the current fingerprint.
private func outcome(_ level: StarlightSurveyorsLevel, _ actions: [StarlightSurveyorsAction]) -> Outcome {
    var play: StarlightSurveyorsPlay = StarlightSurveyorsPlay(level: level)
    do throws(StarlightSurveyorsError) {
        try play.handle(.begin)
        if play.stage == .tutorial { try play.handle(.dismissTutorial) }
        for action in actions { try play.apply(action, expecting: play.fingerprint) }
    } catch {
        return .refused(error)
    }
    return .played(play)
}

/// The play of `level` after `actions`, or nil when one is refused.
private func played(_ level: StarlightSurveyorsLevel,
                    _ actions: [StarlightSurveyorsAction]) -> StarlightSurveyorsPlay? {
    if case .played(let play) = outcome(level, actions) { return play }
    return nil
}

/// Whether `moves` (as the solver's play actions, then `commit`) win `level` through the play.
private func wins(_ level: StarlightSurveyorsLevel, _ moves: [StarlightSurveyorsMove]) -> Bool {
    StarlightSurveyorsSolver.replay(level, StarlightSurveyorsSolver.actions(moves)) != nil
}

/// The puzzle moves of a witness's actions: each turn of a turnable gimbal, each zoom and each lock before the end;
/// nil when an action turns a gimbal the level does not let turn, is an unlock or a commit before the end, or the
/// actions do not end with exactly one commit.
private func moves(_ witness: StarlightSurveyorsWitness) -> [StarlightSurveyorsMove]? {
    let level: StarlightSurveyorsLevel = witness.level
    guard witness.actions.last == .commit else { return nil }
    var result: [StarlightSurveyorsMove] = []
    for action in witness.actions.dropLast() {
        switch action {
        case .turn(let axis, let step):
            guard level.turnable.contains(axis) else { return nil }
            result.append(.turn(axis, step))
        case .zoom(let step):
            result.append(.zoom(step))
        case .lock:
            result.append(.lock)
        case .unlock, .commit:
            return nil
        }
    }
    return result
}

/// The indices of the turns and zooms (the budget-spending moves) of `moves`.
private func spendingIndices(_ moves: [StarlightSurveyorsMove]) -> [Int] {
    var result: [Int] = []
    for index in 0..<moves.count where moves[index] != .lock { result.append(index) }
    return result
}

/// The indices of the locks of `moves`.
private func lockIndices(_ moves: [StarlightSurveyorsMove]) -> [Int] {
    var result: [Int] = []
    for index in 0..<moves.count where moves[index] == .lock { result.append(index) }
    return result
}

/// `level` with budget `budget` (every other value kept), or the level rules' refusal.
private func withBudget(_ level: StarlightSurveyorsLevel,
                        _ budget: Int) -> Result<StarlightSurveyorsLevel, StarlightSurveyorsError> {
    Result { () throws(StarlightSurveyorsError) -> StarlightSurveyorsLevel in
        try StarlightSurveyorsLevel(id: level.id, seed: level.seed, difficulty: level.difficulty, stars: level.stars,
                                    lenses: level.lenses, near: level.near, zooms: level.zooms, zoom: level.zoom,
                                    start: (x: level.start.x, y: level.start.y, z: level.start.z),
                                    turnable: level.turnable, checkpoints: level.checkpoints, budget: budget,
                                    tutorial: level.tutorial)
    }
}

@Suite struct StarlightSurveyorsCatalogTests {
    /// The pinned catalog digest: `StarlightSurveyorsCatalog.digest` over the 100 levels in manifest order, measured
    /// from the production generator (research R4). An intended rule, generator or seed change re-pins it after review.
    static let pinnedDigest: String = "c96489928486697434c08de96a6e22bfac4267aa47fdb4d39cd6c81ae3696e53"

    /// The neighbouring-input seed of the content boundary.
    static let contentSeed: UInt64 = 2_542

    /// The neighbouring-input seed of the novelty boundary.
    static let noveltySeed: UInt64 = 2_547

    /// The manifest holds levels 1 … 100 in order, 20 per band, with distinct planned seeds.
    @Test func manifestHasOneHundredEntriesTwentyPerBand() {
        let entries: [StarlightSurveyorsManifestEntry] = StarlightSurveyorsManifest.entries
        #expect(entries.count == 100)
        var perBand: [Int] = [0, 0, 0, 0, 0]
        var seeds: Set<UInt64> = []
        for (index, entry) in entries.enumerated() {
            #expect(entry.number == index + 1)
            #expect((1...5).contains(entry.band))
            if (1...5).contains(entry.band) { perBand[entry.band - 1] += 1 }
            seeds.insert(entry.plannedSeed)
        }
        #expect(perBand == [20, 20, 20, 20, 20])
        #expect(seeds.count == 100)
    }

    /// The digest over the catalog is pinned and equals R02-F24's catalog digest of the fingerprints; the ids follow
    /// the manifest; no two consecutive levels share their sky or fingerprint (FR-R02G2502-007).
    @Test func catalogMatchesThePinnedDigestAndNeighboursDiffer() throws {
        let all: [CatalogPair] = try pairs()
        #expect(all.count == 100)
        var levels: [StarlightSurveyorsLevel] = []
        var identities: [String] = []
        var fingerprints: Set<String> = []
        for (index, pair) in all.enumerated() {
            let level: StarlightSurveyorsLevel = pair.generated.level
            levels.append(level)
            identities.append(level.fingerprint)
            fingerprints.insert(level.fingerprint)
            #expect(pair.generated.entry.number == index + 1)
            #expect(pair.witness.number == index + 1)
            #expect(level.id == String(format: "starlight-surveyors-%03d", index + 1))
            #expect(level.id == StarlightSurveyorsGenerator.id(index + 1))
            if index > 0 {
                let before: StarlightSurveyorsLevel = all[index - 1].generated.level
                #expect(!StarlightSurveyorsGenerator.sameSky(before, level), "\(level.id) repeats its neighbour's sky")
                #expect(before.fingerprint != level.fingerprint, "\(level.id) repeats its neighbour's fingerprint")
            }
        }
        let digest: String = StarlightSurveyorsCatalog.digest(levels)
        #expect(digest == Self.pinnedDigest, "catalog digest \(digest)")
        #expect(digest == PuzzleCatalog<StarlightSurveyorsPuzzle>.digest(id: "starlight-surveyors",
                                                                         identities: identities))
        #expect(fingerprints.count == 100)
        // The cache hands back the same catalog.
        let again: [StarlightSurveyorsGeneratedLevel] = try StarlightSurveyorsCatalog.levels()
        var same: Bool = again.count == all.count
        if same {
            for index in 0..<all.count where again[index] != all[index].generated { same = false }
        }
        #expect(same, "the cached catalog changed between calls")
    }

    /// Each band's plan length, the manifest's values (the level seed is candidate `skipped`'s derived seed),
    /// R02-F24's standard progression rule on the witness length in manifest order and the band means (never falling:
    /// 3, 4, 5, 6, 7 by construction).
    @Test func everyLevelKeepsItsBandAndTheProgression() throws {
        let all: [CatalogPair] = try pairs()
        var generatedLevels: [StarlightSurveyorsGeneratedLevel] = []
        var sumLengths: [Int] = [0, 0, 0, 0, 0]
        var countPerBand: [Int] = [0, 0, 0, 0, 0]
        for pair in all {
            let level: StarlightSurveyorsLevel = pair.generated.level
            let entry: StarlightSurveyorsManifestEntry = pair.generated.entry
            let length: Int = pair.generated.difficulty.witnessLength
            let profile: StarlightSurveyorsBandProfile = StarlightSurveyorsBandProfile.band(entry.band)
            #expect(length == profile.plan, "\(level.id): length \(length), the band's plan is \(profile.plan)")
            #expect(length == pair.generated.solution.length)
            #expect(length <= level.budget)
            #expect(pair.generated.difficulty.budgetSlack == level.budget - length, "\(level.id)")
            #expect(level.budget == entry.budget)
            #expect(level.difficulty == entry.band)
            #expect(level.seed == SeedDerivation.derive(entry.plannedSeed, index: UInt64(pair.generated.skipped)))
            #expect(level.tutorial == (entry.number <= 3))
            #expect(pair.generated.difficulty.work <= StarlightSurveyorsSolver.workBound)
            #expect((0..<StarlightSurveyorsGenerator.candidateBound).contains(pair.generated.skipped))
            #expect(pair.witness.report.outcome == "won")
            generatedLevels.append(pair.generated)
            if (1...5).contains(entry.band) {
                sumLengths[entry.band - 1] += length
                countPerBand[entry.band - 1] += 1
            }
        }
        #expect(StarlightSurveyorsCatalog.progressionBreach(generatedLevels) == nil)
        #expect(ProgressionRule.standard.breach(StarlightSurveyorsCatalog.difficulties(generatedLevels)) == nil)
        #expect(countPerBand == [20, 20, 20, 20, 20])
        // Twenty levels per band, so the sums order as the means do.
        for band in 1..<5 {
            #expect(sumLengths[band] >= sumLengths[band - 1], "mean length falls at band \(band + 1): \(sumLengths)")
        }
        #expect(sumLengths == [60, 80, 100, 120, 140])
    }

    /// Group `group` (levels 5·group + 1 … 5·group + 5), SC-R02G2502-001, 003, 005: each level regenerated from its
    /// entry and the previous catalog level equals the cached one; the regenerated witness replays to a win within the
    /// budget (the plan alone leaves the play playing); minimality: the solver judged every depth below the plan (one
    /// count per depth, each at least one, the counterexample's count at depth p − 1), a fresh solver run limited to
    /// p − 1 turns and zooms finds no plan, the nearest miss replays through the puzzle contract with fewer turns and
    /// zooms, unsolved, with the stored loss and failure in the stored words, and the work stays within the bound; the
    /// witness file equals the regenerated `encoded()` byte for byte (written first only with
    /// STARLIGHT_SURVEYORS_WRITE_WITNESSES=1) and decodes with full re-verification to the same witness.
    @Test(arguments: Array(0..<20))
    func witnessGroup(group: Int) throws {
        let write: Bool = ProcessInfo.processInfo.environment["STARLIGHT_SURVEYORS_WRITE_WITNESSES"] == "1"
        if write { try FileManager.default.createDirectory(at: witnessDirectory, withIntermediateDirectories: true) }
        let all: [CatalogPair] = try pairs()
        for offset in 0..<5 {
            let index: Int = 5 * group + offset
            let pair: CatalogPair = all[index]
            let witness: StarlightSurveyorsWitness = pair.witness
            let level: StarlightSurveyorsLevel = witness.level
            let solution: StarlightSurveyorsSolution = pair.generated.solution
            let length: Int = solution.length
            // The catalog built a second time, this level's share.
            let previous: StarlightSurveyorsLevel? = index > 0 ? all[index - 1].generated.level : nil
            let rebuilt: StarlightSurveyorsGeneratedLevel =
                try StarlightSurveyorsGenerator.generate(pair.generated.entry, previous: previous)
            #expect(rebuilt == pair.generated, "\(level.id) regenerates differently")
            // The replay.
            let play: StarlightSurveyorsPlay? = played(level, witness.actions)
            #expect(play?.stage == .won, "\(level.id) is not won by its witness")
            #expect((play?.actionsLeft ?? -1) >= 0, "\(level.id)")
            #expect(play?.actionsSpent == length, "\(level.id)")
            let before: StarlightSurveyorsPlay? = played(level, Array(witness.actions.dropLast()))
            #expect(before?.stage == .playing, "\(level.id) is not playing before its commit")
            // Minimality: the solver's counts and a fresh run one depth short.
            #expect(solution.work <= StarlightSurveyorsSolver.workBound, "\(level.id)")
            #expect(solution.countsByDepth.count == length, "\(level.id)")
            for count in solution.countsByDepth { #expect(count >= 1, "\(level.id)") }
            let counterexample: StarlightSurveyorsCounterexample = witness.counterexample
            #expect(counterexample.depth == length - 1, "\(level.id)")
            #expect(counterexample.countsByDepth == solution.countsByDepth, "\(level.id)")
            #expect(counterexample.states == solution.countsByDepth[length - 1], "\(level.id)")
            #expect(counterexample.nearestMiss == solution.nearestMissLoss, "\(level.id)")
            #expect(counterexample.moves == solution.nearestMiss, "\(level.id)")
            #expect(StarlightSurveyorsSolver.solve(level, maxDepth: length - 1) == nil,
                    "\(level.id) has a plan shorter than \(length)")
            // The nearest miss, replayed through the puzzle contract and judged again.
            let reached: StarlightSurveyorsPuzzle.Position =
                try #require(StarlightSurveyorsSolver.position(level, counterexample.moves),
                             "\(level.id): the nearest miss does not replay")
            #expect(spendingIndices(counterexample.moves).count < length, "\(level.id)")
            #expect(!StarlightSurveyorsPuzzle(level: level).isSolved(reached), "\(level.id)")
            #expect(reached.locks.count < level.checkpoints.count, "\(level.id)")
            let loss: StarlightSurveyorsLoss =
                StarlightSurveyorsSolver.loss(level, locked: reached.locks.count, pose: reached.pose)
            #expect(loss == counterexample.nearestMiss, "\(level.id)")
            var locks: [StarlightSurveyorsPose] = reached.locks
            locks.append(reached.pose)
            let judged: StarlightSurveyorsReport = StarlightSurveyorsSky.report(level, pose: reached.pose, locks: locks)
            #expect(judged.failure == counterexample.failure, "\(level.id)")
            #expect(level.failureDescription(counterexample.failure) == counterexample.failureWords, "\(level.id)")
            // The file.
            let data: Data = witness.encoded()
            let name: String = pair.generated.entry.witnessPath
            let url: URL = repositoryRoot.appendingPathComponent(name)
            if write { try data.write(to: url) }
            let storedData: Data = try Data(contentsOf: url)
            #expect(storedData == data, "\(name) differs from the regenerated witness")
            do {
                let decoded: StarlightSurveyorsWitness = try StarlightSurveyorsWitness.decode(storedData)
                #expect(decoded == witness, "\(name) decodes to another witness")
            } catch {
                Issue.record("\(name) does not verify: \(error)")
            }
        }
    }

    /// INV-06 (content), in group `group`: every level has a witness that replays to a win within its budget, and its
    /// difficulty equals a fresh solver run's (the same plan, work, counts below it and budget slack). Neighbouring
    /// input, seed 2_542 + group: a seeded level of the group with its budget one lower still wins exactly when the
    /// plan leaves budget over (else the last turn or zoom is refused `budget`) and has a solver plan exactly then;
    /// with its budget one below the witness length the witness is refused `budget` and the solver finds no plan; and
    /// its witness carrying the edited level is refused `r02-g25.witness` or `r02-g25.malformed`.
    @Test(arguments: Array(0..<20))
    func testStarlightSurveyorsContentBoundary(group: Int) throws {
        let groupList: [CatalogPair] = try groupPairs(group)
        for pair in groupList {
            let witness: StarlightSurveyorsWitness = pair.witness
            let level: StarlightSurveyorsLevel = witness.level
            let play: StarlightSurveyorsPlay? = played(level, witness.actions)
            #expect(play?.stage == .won && (play?.actionsSpent ?? Int.max) <= level.budget, "\(level.id)")
            #expect(play?.actionsLeft == witness.difficulty.budgetSlack, "\(level.id)")
            let size: Int = StarlightSurveyorsBandProfile.band(level.difficulty).plan
            let fresh: StarlightSurveyorsSolution = try #require(StarlightSurveyorsSolver.solve(level, maxDepth: size),
                                                                 "\(level.id) has no solver plan")
            #expect(fresh == pair.generated.solution, "\(level.id)")
            #expect(fresh.actions == witness.actions, "\(level.id)")
            #expect(witness.difficulty.work == fresh.work, "\(level.id)")
            #expect(witness.difficulty.countsByDepth == fresh.countsByDepth, "\(level.id)")
            #expect(witness.difficulty.witnessLength == fresh.length, "\(level.id)")
            #expect(witness.difficulty.budgetSlack == level.budget - fresh.length, "\(level.id)")
            #expect(witness.difficulty == StarlightSurveyorsDifficulty(level: level, solution: fresh), "\(level.id)")
        }
        // Neighbouring input: a seeded level of the group, its budget lowered.
        var random: SeededRandom = SeededRandom(seed: Self.contentSeed &+ UInt64(group))
        let witness: StarlightSurveyorsWitness = groupList[random.index(below: groupList.count)].witness
        let level: StarlightSurveyorsLevel = witness.level
        let length: Int = witness.difficulty.witnessLength
        let slack: Int = witness.difficulty.budgetSlack
        #expect(level.budget == length + slack, "\(level.id)")
        // One lower: wins exactly when the plan leaves budget over.
        switch withBudget(level, level.budget - 1) {
        case .success(let lowered):
            switch outcome(lowered, witness.actions) {
            case .played(let result):
                #expect(result.stage == .won && slack >= 1, "\(level.id) budget − 1, slack \(slack)")
            case .refused(let error):
                #expect(slack == 0 && error == .budget, "\(level.id) budget − 1, slack \(slack): \(error)")
            }
            let plan: StarlightSurveyorsSolution? = StarlightSurveyorsSolver.solve(lowered, maxDepth: length)
            #expect((plan != nil) == (slack >= 1), "\(level.id) budget − 1, slack \(slack)")
            // The witness carrying the edited level is refused.
            let edited: StarlightSurveyorsWitness = StarlightSurveyorsWitness(
                number: witness.number, level: lowered, actions: witness.actions, digests: witness.digests,
                fingerprints: witness.fingerprints, report: witness.report, counterexample: witness.counterexample,
                difficulty: witness.difficulty, skipped: witness.skipped)
            #expect(edited != witness)
            do {
                _ = try StarlightSurveyorsWitness.decode(edited.encoded())
                Issue.record("a witness of \(level.id) with its budget one lower decodes")
            } catch {
                let code: String = error.reasonCode
                #expect(code == "r02-g25.witness" || code == "r02-g25.malformed", "\(level.id): \(error)")
            }
        case .failure(let error):
            Issue.record("\(level.id) budget − 1 is refused: \(error)")
        }
        // One below the witness length: the last turn or zoom is refused and the solver finds no plan.
        switch withBudget(level, length - 1) {
        case .success(let short):
            switch outcome(short, witness.actions) {
            case .played(let result):
                Issue.record("\(level.id) plays its witness below its length: \(result.stage)")
            case .refused(let error):
                #expect(error == .budget, "\(level.id) below its length: \(error)")
            }
            #expect(StarlightSurveyorsSolver.solve(short, maxDepth: length) == nil, "\(level.id) below its length")
        case .failure(let error):
            Issue.record("\(level.id) below its length is refused: \(error)")
        }
        #expect(try StarlightSurveyorsWitness.decode(witness.encoded()) == witness)
    }

    /// INV-12 (novelty): the mechanic is checked, not its name. Every witness is turns of the level's turnable
    /// gimbals, zooms, exactly one lock per checkpoint and exactly one closing commit (the solver's moves), and
    /// removing any one turn or zoom makes the commit fail. Neighbouring input, seed 2_547: dropping one seeded turn or
    /// zoom, or one seeded lock, of a seeded witness never wins.
    @Test func testStarlightSurveyorsNoveltyBoundary() throws {
        let all: [CatalogPair] = try pairs()
        #expect(all.count == 100)
        for pair in all {
            let witness: StarlightSurveyorsWitness = pair.witness
            let level: StarlightSurveyorsLevel = witness.level
            var commits: Int = 0
            for action in witness.actions where action == .commit { commits += 1 }
            #expect(commits == 1 && witness.actions.last == .commit, "\(level.id)")
            let planned: [StarlightSurveyorsMove] = try #require(moves(witness), "\(level.id) has another action shape")
            #expect(planned == pair.generated.solution.moves, "\(level.id)")
            #expect(StarlightSurveyorsSolver.actions(planned) == witness.actions, "\(level.id)")
            #expect(lockIndices(planned).count == level.checkpoints.count, "\(level.id)")
            #expect(spendingIndices(planned).count == witness.difficulty.witnessLength, "\(level.id)")
            #expect(wins(level, planned), "\(level.id)")
            for index in spendingIndices(planned) {
                var reduced: [StarlightSurveyorsMove] = planned
                reduced.remove(at: index)
                #expect(!wins(level, reduced), "\(level.id) still wins without move \(index + 1)")
            }
        }
        var random: SeededRandom = SeededRandom(seed: Self.noveltySeed)
        for _ in 0..<20 {
            let pair: CatalogPair = all[random.index(below: all.count)]
            let planned: [StarlightSurveyorsMove] = pair.generated.solution.moves
            let spending: [Int] = spendingIndices(planned)
            var reduced: [StarlightSurveyorsMove] = planned
            reduced.remove(at: spending[random.index(below: spending.count)])
            #expect(!wins(pair.witness.level, reduced), "\(pair.witness.level.id) wins with one turn or zoom dropped")
            let locks: [Int] = lockIndices(planned)
            var unlocked: [StarlightSurveyorsMove] = planned
            unlocked.remove(at: locks[random.index(below: locks.count)])
            #expect(!wins(pair.witness.level, unlocked), "\(pair.witness.level.id) wins with one lock dropped")
        }
    }

    /// The witness directory holds exactly the 100 files 001 … 100.
    @Test func thereAreOneHundredWitnessFiles() throws {
        let all: [String] = try FileManager.default.contentsOfDirectory(atPath: witnessDirectory.path)
        var names: [String] = []
        for name in all where name.hasSuffix(".witness.json") { names.append(name) }
        #expect(names.count == 100)
        #expect(names.sorted().first == "001.witness.json")
        #expect(names.sorted().last == "100.witness.json")
    }
}
