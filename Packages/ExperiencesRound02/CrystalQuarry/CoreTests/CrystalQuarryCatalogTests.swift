// CrystalQuarryCatalogTests — feature 532 (R02-G24-02) T-R02G2402-007 (FR-R02G2402-001 … 007; SC-R02G2402-001 …
// 005; clarifications Q2 … Q5), on the rule kernel of feature 531 (R02-G24-01), modelled on ErosionPainterCatalogTests
// (feature 522). The 100-level catalog (`CrystalQuarryCatalog.levels()`, each level generated after the one before it
// — the neighbour rule's input — and built once per process, a shared cost): manifest shape (20 levels per band), the
// pinned catalog digest over the 100 fingerprints, R02-F24's standard progression rule on the witness length in
// manifest order and non-decreasing band means (2, 2, 3, 3, 4 by construction), no two consecutive levels with the same
// rock (`CrystalQuarryGenerator.sameRock`) or fingerprint (the neighbour rule); in 20 groups of 5 levels: every witness
// replayed to a win through the play within its budget, its minimality proof (the solver's counts at every depth below
// the plan, a fresh solver run one depth short finding nothing, the nearest miss failing as stored), the witness file
// docs/games/crystal-quarry/levels/NNN.witness.json equal byte for byte to the regenerated
// `CrystalQuarryWitness(generated:).encoded()` and decoded with full re-verification; the named invariant tests
// `testCrystalQuarryContentBoundary` (INV-06, in the 20 groups: every level has a witness that replays to a win within
// its budget and its difficulty equals a fresh solver run's work; neighbouring input, seed 2_532: a seeded level of the
// group with its energy one lower wins exactly when the plan leaves energy over, with its energy one below the plan's
// cost fails `energy` or is refused by the level rules, and its witness with the edited level is refused
// `r02-g24.witness` or `r02-g24.malformed`) and `testCrystalQuarryNoveltyBoundary` (INV-12: every witness is selects,
// splits on the level's cleavage planes, lifts and exactly one closing commit, and removing any one split or lift
// makes the commit fail; neighbouring input, seed 2_537: dropping one seeded move of a seeded witness never wins).
// The files are written only when CRYSTAL_QUARRY_WRITE_WITNESSES=1 is set (`swift test --no-parallel`). Explicit
// types and plain loops (CI type-check rule); short runs; no wall-clock asserts.
import Foundation
import Testing
import VisualCoreSimulation
@testable import CrystalQuarryCore

/// The repository's witness directory, found from this file (five levels up: CoreTests, CrystalQuarry, the package,
/// Packages).
private let witnessDirectory: URL = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    .deletingLastPathComponent().deletingLastPathComponent()
    .appendingPathComponent("docs/games/crystal-quarry/levels", isDirectory: true)

/// The file name of level `number`'s witness, `NNN.witness.json`.
private func witnessName(_ number: Int) -> String {
    String(format: "%03d", number) + ".witness.json"
}

/// The generated catalog and its witnesses in manifest order, built once per process (lazily, thread-safe).
private let catalogPairs: Result<[CatalogPair], CrystalQuarryError> = Result {
    () throws(CrystalQuarryError) -> [CatalogPair] in
    var pairs: [CatalogPair] = []
    for generated in try CrystalQuarryCatalog.levels() {
        pairs.append(CatalogPair(generated: generated, witness: CrystalQuarryWitness(generated: generated)))
    }
    return pairs
}

/// One catalog level with the witness regenerated from it.
private struct CatalogPair: Sendable {
    /// The generated level with its certificate.
    let generated: CrystalQuarryGeneratedLevel
    /// `CrystalQuarryWitness(generated:)` of ``generated``.
    let witness: CrystalQuarryWitness
}

/// The 100 catalog pairs in manifest order.
private func pairs() throws -> [CatalogPair] { try catalogPairs.get() }

/// The five catalog pairs of group `group` (levels 5·group + 1 … 5·group + 5).
private func groupPairs(_ group: Int) throws -> [CatalogPair] {
    let all: [CatalogPair] = try pairs()
    return Array(all[(5 * group)..<(5 * group + 5)])
}

/// A fresh play of `level`, begun and past its tutorial, with `actions` applied; nil when the play refuses one.
private func played(_ level: CrystalQuarryLevel, _ actions: [CrystalQuarryAction]) -> CrystalQuarryPlay? {
    var play: CrystalQuarryPlay = CrystalQuarryPlay(level: level)
    do {
        try play.handle(.begin)
        if play.stage == .tutorial { try play.handle(.dismissTutorial) }
        for action in actions {
            guard play.stage == .playing else { return nil }
            try play.apply(action, expecting: play.fingerprint)
        }
    } catch {
        return nil
    }
    return play
}

/// Whether `moves` (as the solver's play actions, then `commit`) win `level` through the play.
private func wins(_ level: CrystalQuarryLevel, _ moves: [CrystalQuarryMove]) -> Bool {
    CrystalQuarrySolver.replay(level, CrystalQuarrySolver.actions(level, moves)) != nil
}

/// The moves of a witness's actions: from the level's first plane selected, each `select` changes the plane, each
/// `split(cell)` is a split on the selected plane and each `lift(cell)` a lift; nil when an action is not a select,
/// split or lift before the end, a plane is not one of the level's, or the actions do not end with exactly one commit.
private func moves(_ witness: CrystalQuarryWitness) -> [CrystalQuarryMove]? {
    let level: CrystalQuarryLevel = witness.level
    guard witness.actions.last == .commit, var selected = level.planes.first else { return nil }
    var result: [CrystalQuarryMove] = []
    for action in witness.actions.dropLast() {
        switch action {
        case .select(let plane):
            guard level.planes.contains(plane) else { return nil }
            selected = plane
        case .split(let cell):
            guard level.planes.contains(selected) else { return nil }
            result.append(.split(cell, selected))
        case .lift(let cell):
            result.append(.lift(cell))
        case .rotate, .unsplit, .unlift, .commit:
            return nil
        }
    }
    return result
}

/// `level` with energy `energy` (every other value kept), or the level rules' refusal.
private func withEnergy(_ level: CrystalQuarryLevel, _ energy: Int) -> Result<CrystalQuarryLevel, CrystalQuarryError> {
    Result { () throws(CrystalQuarryError) -> CrystalQuarryLevel in
        try CrystalQuarryLevel(id: level.id, seed: level.seed, difficulty: level.difficulty, width: level.width,
                               height: level.height, seeds: level.seeds, bedrock: level.bedrock, nodes: level.nodes,
                               seams: level.seams, planes: level.planes, energy: energy, budget: level.budget,
                               tutorial: level.tutorial)
    }
}

@Suite struct CrystalQuarryCatalogTests {
    /// The pinned catalog digest: `CrystalQuarryCatalog.digest` over the 100 levels in manifest order, measured on
    /// 2026-11-29 from the production generator. An intended rule, generator or seed change re-pins it after review.
    static let pinnedDigest: String = "eae8c1a8ae29f99abd7fb1a23096ad4a792bd0038e43ee87d8ec8bb1607501ef"

    /// The neighbouring-input seed of the content boundary.
    static let contentSeed: UInt64 = 2_532

    /// The neighbouring-input seed of the novelty boundary.
    static let noveltySeed: UInt64 = 2_537

    @Test func manifestHasOneHundredEntriesTwentyPerBand() {
        let entries: [CrystalQuarryManifestEntry] = CrystalQuarryManifest.entries
        #expect(entries.count == 100)
        var perBand: [Int] = [0, 0, 0, 0, 0]
        var seeds: Set<UInt64> = []
        for (index, entry) in entries.enumerated() {
            #expect(entry.number == index + 1)
            #expect((1...5).contains(entry.band))
            perBand[entry.band - 1] += 1
            seeds.insert(entry.plannedSeed)
        }
        #expect(perBand == [20, 20, 20, 20, 20])
        #expect(seeds.count == 100)
    }

    /// The digest over the catalog is pinned and equals R02-F24's catalog digest of the fingerprints; the ids follow
    /// the manifest; no two consecutive levels share their rock or fingerprint (FR-R02G2402-007).
    @Test func catalogMatchesThePinnedDigestAndNeighboursDiffer() throws {
        let all: [CatalogPair] = try pairs()
        #expect(all.count == 100)
        var levels: [CrystalQuarryLevel] = []
        var identities: [String] = []
        var fingerprints: Set<String> = []
        for (index, pair) in all.enumerated() {
            let level: CrystalQuarryLevel = pair.generated.level
            levels.append(level)
            identities.append(level.fingerprint)
            fingerprints.insert(level.fingerprint)
            #expect(pair.generated.entry.number == index + 1)
            #expect(pair.witness.number == index + 1)
            #expect(level.id == String(format: "crystal-quarry-%03d", index + 1))
            if index > 0 {
                let before: CrystalQuarryLevel = all[index - 1].generated.level
                #expect(!CrystalQuarryGenerator.sameRock(before, level), "\(level.id) repeats its neighbour's rock")
                #expect(before.fingerprint != level.fingerprint, "\(level.id) repeats its neighbour's fingerprint")
            }
        }
        let digest: String = CrystalQuarryCatalog.digest(levels)
        #expect(digest == Self.pinnedDigest, "catalog digest \(digest)")
        #expect(digest == PuzzleCatalog<CrystalQuarryPuzzle>.digest(id: "crystal-quarry", identities: identities))
        #expect(fingerprints.count == 100)
    }

    /// Each band's plan length, the manifest's values (the level seed is candidate `skipped`'s derived seed),
    /// R02-F24's standard progression rule on the witness length in manifest order and the band means (never falling:
    /// 2, 2, 3, 3, 4 by construction).
    @Test func everyLevelKeepsItsBandAndTheProgression() throws {
        let all: [CatalogPair] = try pairs()
        var generatedLevels: [CrystalQuarryGeneratedLevel] = []
        var sumLengths: [Int] = [0, 0, 0, 0, 0]
        var countPerBand: [Int] = [0, 0, 0, 0, 0]
        for pair in all {
            let level: CrystalQuarryLevel = pair.generated.level
            let entry: CrystalQuarryManifestEntry = pair.generated.entry
            let length: Int = pair.generated.difficulty.witnessLength
            let profile: CrystalQuarryBandProfile = CrystalQuarryBandProfile.band(entry.band)
            #expect(length == profile.plan, "\(level.id): \(length) actions, the band's plan is \(profile.plan)")
            #expect(length == pair.generated.solution.length)
            #expect(length <= level.budget)
            #expect(level.budget == entry.budget)
            #expect(level.difficulty == entry.band)
            #expect(level.seed == SeedDerivation.derive(entry.plannedSeed, index: UInt64(pair.generated.skipped)))
            #expect(level.tutorial == (entry.number <= 3))
            #expect(pair.generated.difficulty.work <= CrystalQuarrySolver.workBound)
            #expect((0..<CrystalQuarryGenerator.candidateBound).contains(pair.generated.skipped))
            #expect(pair.witness.report.outcome == "won")
            generatedLevels.append(pair.generated)
            sumLengths[entry.band - 1] += length
            countPerBand[entry.band - 1] += 1
        }
        #expect(CrystalQuarryCatalog.progressionBreach(generatedLevels) == nil)
        #expect(ProgressionRule.standard.breach(CrystalQuarryCatalog.difficulties(generatedLevels)) == nil)
        #expect(countPerBand == [20, 20, 20, 20, 20])
        // Twenty levels per band, so the sums order as the means do.
        for band in 1..<5 {
            #expect(sumLengths[band] >= sumLengths[band - 1], "mean length falls at band \(band + 1): \(sumLengths)")
        }
        #expect(sumLengths == [40, 40, 60, 60, 80])
    }

    /// Group `group` (levels 5·group + 1 … 5·group + 5), SC-R02G2402-001 … 003: the regenerated witness replays to a
    /// win within the budget (the plan alone leaves the play playing); minimality: the solver judged every depth below
    /// the plan (one count per depth, the counterexample's count at depth p − 1), a fresh solver run limited to p − 1
    /// actions finds no plan and the nearest miss fails as stored; the witness file equals the regenerated
    /// `encoded()` byte for byte (written first only with CRYSTAL_QUARRY_WRITE_WITNESSES=1) and decodes with full
    /// re-verification (`verify()` re-derives the level with no previous level) to the same witness.
    @Test(arguments: Array(0..<20))
    func witnessGroup(group: Int) throws {
        let write: Bool = ProcessInfo.processInfo.environment["CRYSTAL_QUARRY_WRITE_WITNESSES"] == "1"
        if write { try FileManager.default.createDirectory(at: witnessDirectory, withIntermediateDirectories: true) }
        for pair in try groupPairs(group) {
            let witness: CrystalQuarryWitness = pair.witness
            let level: CrystalQuarryLevel = witness.level
            let solution: CrystalQuarrySolution = pair.generated.solution
            let length: Int = solution.length
            // The replay.
            let play: CrystalQuarryPlay? = played(level, witness.actions)
            #expect(play?.stage == .won, "\(level.id) is not won by its witness")
            #expect((play?.actionsLeft ?? -1) >= 0, "\(level.id)")
            #expect(play?.actionsSpent == length, "\(level.id)")
            let before: CrystalQuarryPlay? = played(level, Array(witness.actions.dropLast()))
            #expect(before?.stage == .playing, "\(level.id) is not playing before its commit")
            // Minimality: the solver's counts and a fresh run one depth short.
            #expect(solution.countsByDepth.count == length, "\(level.id)")
            #expect(solution.countsByDepth.first == 1, "\(level.id)")
            #expect(witness.counterexample.depth == length - 1, "\(level.id)")
            #expect(witness.counterexample.plans == solution.countsByDepth[length - 1], "\(level.id)")
            #expect(CrystalQuarrySolver.solve(level, maxDepth: length - 1) == nil,
                    "\(level.id) has a plan shorter than \(length)")
            let miss: CrystalQuarryReport = CrystalQuarryRock.report(level, plan: witness.counterexample.plan)
            #expect(!miss.wins && miss.failure == witness.counterexample.failure, "\(level.id)")
            #expect(CrystalQuarrySolver.loss(level, miss) == witness.counterexample.nearestMiss, "\(level.id)")
            // The file.
            let data: Data = witness.encoded()
            let url: URL = witnessDirectory.appendingPathComponent(witnessName(witness.number))
            if write { try data.write(to: url) }
            let storedData: Data = try Data(contentsOf: url)
            #expect(storedData == data, "\(witnessName(witness.number)) differs from the regenerated witness")
            do {
                let decoded: CrystalQuarryWitness = try CrystalQuarryWitness.decode(storedData)
                #expect(decoded == witness, "\(witnessName(witness.number)) decodes to another witness")
            } catch {
                Issue.record("\(witnessName(witness.number)) does not verify: \(error)")
            }
        }
    }

    /// INV-06 (content), in group `group`: every level has a witness that replays to a win within its budget, and its
    /// difficulty equals a fresh solver run's (the same plan, work and plans judged below it). Neighbouring input, seed
    /// 2_532 + group: a seeded level of the group with its energy one lower still wins exactly when the plan leaves
    /// energy over; with its energy one below the plan's cost its witness fails `energy` or the level rules refuse
    /// it; and its witness carrying the edited level is refused `r02-g24.witness` or `r02-g24.malformed`.
    @Test(arguments: Array(0..<20))
    func testCrystalQuarryContentBoundary(group: Int) throws {
        let groupList: [CatalogPair] = try groupPairs(group)
        for pair in groupList {
            let witness: CrystalQuarryWitness = pair.witness
            let level: CrystalQuarryLevel = witness.level
            let play: CrystalQuarryPlay? = played(level, witness.actions)
            #expect(play?.stage == .won && (play?.actionsSpent ?? Int.max) <= level.budget, "\(level.id)")
            let size: Int = CrystalQuarryBandProfile.band(level.difficulty).plan
            let fresh: CrystalQuarrySolution = try #require(CrystalQuarrySolver.solve(level, maxDepth: size),
                                                            "\(level.id) has no solver plan")
            #expect(fresh == pair.generated.solution, "\(level.id)")
            #expect(fresh.actions == witness.actions, "\(level.id)")
            #expect(witness.difficulty.work == fresh.work, "\(level.id)")
            var searched: Int = 0
            for count in fresh.countsByDepth { searched += count }
            #expect(witness.difficulty.searchedBelow == searched, "\(level.id)")
            #expect(witness.difficulty == CrystalQuarryDifficulty(level: level, solution: fresh), "\(level.id)")
        }
        // Neighbouring input: a seeded level of the group, its energy lowered.
        var random: SeededRandom = SeededRandom(seed: Self.contentSeed &+ UInt64(group))
        let witness: CrystalQuarryWitness = groupList[random.index(below: groupList.count)].witness
        let level: CrystalQuarryLevel = witness.level
        let slack: Int = witness.difficulty.energySlack
        #expect(slack == witness.report.energyLeft, "\(level.id)")
        #expect(level.energy == witness.report.energySpent + slack, "\(level.id)")
        // One lower: wins exactly when the plan leaves energy over.
        switch withEnergy(level, level.energy - 1) {
        case .success(let lowered):
            let outcome: CrystalQuarryPlay? = played(lowered, witness.actions)
            #expect((outcome?.stage == .won) == (slack >= 1), "\(level.id) energy − 1, slack \(slack)")
            if slack == 0 {
                if case .energy = outcome?.failure {} else {
                    Issue.record("\(level.id) energy − 1 fails otherwise: \(String(describing: outcome?.failure))")
                }
            }
            // The witness carrying the edited level is refused.
            let edited: CrystalQuarryWitness = CrystalQuarryWitness(
                number: witness.number, level: lowered, actions: witness.actions, digests: witness.digests,
                fingerprints: witness.fingerprints, report: witness.report, counterexample: witness.counterexample,
                difficulty: witness.difficulty, skipped: witness.skipped)
            #expect(edited != witness)
            do {
                _ = try CrystalQuarryWitness.decode(edited.encoded())
                Issue.record("a witness of \(level.id) with its energy one lower decodes")
            } catch {
                let code: String = error.reasonCode
                #expect(code == "r02-g24.witness" || code == "r02-g24.malformed", "\(level.id): \(error)")
            }
        case .failure(let error):
            #expect(level.energy == 1 && error == .level("energy"), "\(level.id) energy − 1: \(error)")
        }
        // One below the plan's cost: the commit fails `energy`, or the level rules refuse the energy.
        switch withEnergy(level, witness.report.energySpent - 1) {
        case .success(let short):
            let outcome: CrystalQuarryPlay? = played(short, witness.actions)
            #expect(outcome?.stage != .won, "\(level.id) wins below its plan's cost")
            if case .energy = outcome?.failure {} else {
                Issue.record("\(level.id) below cost fails otherwise: \(String(describing: outcome?.failure))")
            }
        case .failure(let error):
            #expect(error == .level("energy"), "\(level.id) below cost: \(error)")
        }
        #expect(try CrystalQuarryWitness.decode(witness.encoded()) == witness)
    }

    /// INV-12 (novelty): the mechanic is checked, not its name. Every witness is selects of the level's planes, splits
    /// on the selected cleavage plane, lifts and exactly one closing commit (the solver's moves), and removing any one
    /// split or lift makes the commit fail. Neighbouring input, seed 2_537: dropping one seeded move of a seeded
    /// witness never wins.
    @Test func testCrystalQuarryNoveltyBoundary() throws {
        let all: [CatalogPair] = try pairs()
        #expect(all.count == 100)
        for pair in all {
            let witness: CrystalQuarryWitness = pair.witness
            let level: CrystalQuarryLevel = witness.level
            var commits: Int = 0
            for action in witness.actions where action == .commit { commits += 1 }
            #expect(commits == 1 && witness.actions.last == .commit, "\(level.id)")
            let planned: [CrystalQuarryMove] = try #require(moves(witness), "\(level.id) has another action shape")
            #expect(planned == pair.generated.solution.moves, "\(level.id)")
            #expect(CrystalQuarrySolver.actions(level, planned) == witness.actions, "\(level.id)")
            #expect(wins(level, planned), "\(level.id)")
            for index in 0..<planned.count {
                var reduced: [CrystalQuarryMove] = planned
                reduced.remove(at: index)
                #expect(!wins(level, reduced), "\(level.id) still wins without move \(index + 1)")
            }
        }
        var random: SeededRandom = SeededRandom(seed: Self.noveltySeed)
        for _ in 0..<20 {
            let pair: CatalogPair = all[random.index(below: all.count)]
            var reduced: [CrystalQuarryMove] = pair.generated.solution.moves
            reduced.remove(at: random.index(below: reduced.count))
            #expect(!wins(pair.witness.level, reduced), "\(pair.witness.level.id) wins with one move dropped")
        }
    }

    @Test func thereAreOneHundredWitnessFiles() throws {
        let all: [String] = try FileManager.default.contentsOfDirectory(atPath: witnessDirectory.path)
        var names: [String] = []
        for name in all where name.hasSuffix(".witness.json") { names.append(name) }
        #expect(names.count == 100)
        #expect(names.sorted().first == "001.witness.json")
        #expect(names.sorted().last == "100.witness.json")
    }
}
