// ErosionPainterCatalogTests — feature 522 (R02-G23-02) T-R02G2302-007 (FR-R02G2302-001 … 008; SC-R02G2302-001 …
// 005; clarifications Q2 … Q5). The 100-level catalog on the rule kernel of feature 521 (R02-G23-01): manifest shape
// (20 levels per band), the pinned catalog digest over the 100 fingerprints, R02-F24's standard progression rule on the
// witness length in manifest order and non-decreasing band means (1, 2, 3, 3, 4 by construction), no two consecutive
// levels on the same board (`ErosionPainterGenerator.sameBoard`, the neighbour rule), every stored witness replayed to
// a win through the play within its budget, one fully re-verified decode per band, the named invariant tests
// `testErosionPainterContentBoundary` (INV-06, in the 20 groups of 5 levels: every witness replays to a win within its
// budget and its difficulty's work and arrangements searched below the plan equal the solver's run; neighbouring
// input, seed 2_527: one seeded edit of one seeded witness per group — an action turned into another legal kind on its
// cell, a digest character or a difficulty count — is refused `r02-g23.witness` or `r02-g23.malformed`) and
// `testErosionPainterNoveltyBoundary` (INV-12: every witness is raise, lower, spillway and rain actions then `run`, and
// removing any one action of the plan makes the run fail; neighbouring input, seed 2_527: dropping one seeded action
// of a sampled witness never wins), and the witness files in docs/games/erosion-painter/levels/ compared byte for byte
// with the regenerated witnesses in 20 groups of 5 levels (each level generated after the stored level before it, the
// neighbour rule's input, and cached per process in a thread-safe store). The files are written only when
// EROSION_PAINTER_WRITE_WITNESSES=1 is set, with `swift test --no-parallel` so the groups run in order. Stored files
// are read with the plain decoder except in the re-verified tests (decode regenerates a candidate and re-runs the
// solver). Explicit types and plain loops (CI type-check rule). Modelled on MyceliumArchitectCatalogTests (feature
// 512).
import Foundation
import Synchronization
@testable import ErosionPainterCore
import Testing
import VisualCoreSimulation

/// The repository's witness directory, found from this file (five levels up: CoreTests, ErosionPainter, the package,
/// Packages).
private let witnessDirectory: URL = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    .deletingLastPathComponent().deletingLastPathComponent()
    .appendingPathComponent("docs/games/erosion-painter/levels", isDirectory: true)

/// The file name of level `number`'s witness, `NNN.witness.json`.
private func witnessName(_ number: Int) -> String {
    String(format: "%03d", number) + ".witness.json"
}

/// The stored witness of level `number`, read with the plain decoder (the level re-checked by its own rules).
private func storedWitness(_ number: Int) throws -> ErosionPainterWitness {
    let data: Data = try Data(contentsOf: witnessDirectory.appendingPathComponent(witnessName(number)))
    return try JSONDecoder().decode(ErosionPainterWitness.self, from: data)
}

/// The 100 stored witnesses, read once per test process.
private let stored: Result<[ErosionPainterWitness], any Error> = Result {
    var result: [ErosionPainterWitness] = []
    for entry in ErosionPainterManifest.entries { result.append(try storedWitness(entry.number)) }
    return result
}

/// The 100 stored witnesses in manifest order.
private func storedWitnesses() throws -> [ErosionPainterWitness] { try stored.get() }

/// The generated levels of this process, by number (each generated after the stored level before it).
private let generatedCache: Mutex<[Int: ErosionPainterGeneratedLevel]> =
    Mutex<[Int: ErosionPainterGeneratedLevel]>([:])

/// The generated level `number`, after the stored level `number − 1` (none for level 1), cached per process.
private func generatedLevel(_ number: Int) throws -> ErosionPainterGeneratedLevel {
    if let cached = generatedCache.withLock({ $0[number] }) { return cached }
    let previous: ErosionPainterLevel? = number > 1 ? try storedWitness(number - 1).level : nil
    let generated: ErosionPainterGeneratedLevel = try ErosionPainterGenerator.generate(
        ErosionPainterManifest.entries[number - 1], previous: previous)
    generatedCache.withLock { $0[number] = generated }
    return generated
}

/// The plan of a witness: its actions without the closing run.
private func plan(_ witness: ErosionPainterWitness) -> [ErosionPainterAction] {
    var result: [ErosionPainterAction] = []
    for action in witness.actions where action != .run { result.append(action) }
    return result
}

/// A fresh play of `level`, begun and past its tutorial, with `actions` applied; nil when the play refuses one.
private func played(_ level: ErosionPainterLevel, _ actions: [ErosionPainterAction]) -> ErosionPainterPlay? {
    var play: ErosionPainterPlay = ErosionPainterPlay(level: level)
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

/// Whether `actions` then `run` win `level` through the play.
private func winsWithRun(_ level: ErosionPainterLevel, _ actions: [ErosionPainterAction]) -> Bool {
    ErosionPainterGenerator.replayWins(level, actions + [.run])
}

@Suite struct ErosionPainterCatalogTests {
    /// The pinned catalog digest: `ErosionPainterGenerator.digest` over the 100 levels in manifest order, measured
    /// on 2026-11-28 from the production generator. An intended rule, generator or seed change re-pins it after review.
    static let pinnedDigest: String = "4237a40d4bf37d5afd9d7508ffc636bd6cc40b8bf237fa70fee0a4cb5b0aae83"

    /// The neighbouring-input seed of the invariant tests.
    static let neighbourSeed: UInt64 = 2_527

    @Test func manifestHasOneHundredEntriesTwentyPerBand() {
        let entries: [ErosionPainterManifestEntry] = ErosionPainterManifest.entries
        #expect(entries.count == 100)
        var perBand: [Int] = [0, 0, 0, 0, 0]
        var seeds: Set<UInt64> = []
        for (index, entry) in entries.enumerated() {
            #expect(entry.number == index + 1)
            #expect((1...5).contains(entry.band))
            #expect((8...19).contains(entry.budget))
            perBand[entry.band - 1] += 1
            seeds.insert(entry.plannedSeed)
        }
        #expect(perBand == [20, 20, 20, 20, 20])
        #expect(seeds.count == 100)
    }

    /// The digest over the stored levels (equal to the generated ones: see the group tests) is pinned; the ids follow
    /// the manifest; no two consecutive levels share a board (FR-R02G2302-007).
    @Test func catalogMatchesThePinnedDigestAndNeighboursDiffer() throws {
        let witnesses: [ErosionPainterWitness] = try storedWitnesses()
        #expect(witnesses.count == 100)
        var levels: [ErosionPainterLevel] = []
        var fingerprints: Set<String> = []
        for (index, witness) in witnesses.enumerated() {
            levels.append(witness.level)
            fingerprints.insert(witness.level.fingerprint)
            #expect(witness.number == index + 1)
            #expect(witness.level.id == String(format: "erosion-painter-%03d", index + 1))
            #expect(witness.level.rainSites != nil, "\(witness.level.id) declares no rain sites")
            if index > 0 {
                let before: ErosionPainterLevel = witnesses[index - 1].level
                #expect(!ErosionPainterGenerator.sameBoard(before, witness.level),
                        "\(witness.level.id) repeats its neighbour's board")
            }
        }
        let digest: String = ErosionPainterGenerator.digest(levels)
        #expect(digest == Self.pinnedDigest, "catalog digest \(digest)")
        var identities: [String] = []
        for level in levels { identities.append(level.fingerprint) }
        #expect(digest == PuzzleCatalog<ErosionPainterPuzzle>.digest(id: "erosion-painter",
                                                                         identities: identities))
        #expect(fingerprints.count == 100)
    }

    /// Winnable within the budget, each band's plan length, R02-F24's standard progression rule on the witness length
    /// in manifest order and the band means (never falling) over the stored difficulties.
    @Test func everyLevelKeepsItsBandAndTheProgression() throws {
        let witnesses: [ErosionPainterWitness] = try storedWitnesses()
        var difficulties: [PuzzleDifficulty] = []
        var sumActions: [Int] = [0, 0, 0, 0, 0]
        var countPerBand: [Int] = [0, 0, 0, 0, 0]
        for witness in witnesses {
            let level: ErosionPainterLevel = witness.level
            let entry: ErosionPainterManifestEntry = ErosionPainterManifest.entries[witness.number - 1]
            let count: Int = plan(witness).count
            #expect(witness.actions.last == .run)
            #expect(witness.actions.count == count + 1)
            #expect(count == witness.difficulty.witnessLength)
            #expect(count >= 1)
            #expect(count <= level.budget)
            #expect(level.budget == entry.budget)
            #expect(level.difficulty == entry.band)
            #expect(level.seed == entry.plannedSeed)
            #expect(level.tutorial == (witness.number <= 3))
            let profile: ErosionPainterBandProfile = ErosionPainterBandProfile.band(level.difficulty)
            #expect(count == profile.plan, "\(level.id): \(count) actions, the band's plan is \(profile.plan)")
            #expect(witness.counterexample.depth == count - 1)
            #expect(witness.difficulty.work <= ErosionPainterSolver.workBound)
            #expect((0..<ErosionPainterGenerator.candidateBound).contains(witness.skipped))
            #expect(witness.report.outcome == "won")
            difficulties.append(PuzzleDifficulty(shortest: count, explored: witness.difficulty.work))
            sumActions[level.difficulty - 1] += count
            countPerBand[level.difficulty - 1] += 1
        }
        #expect(ProgressionRule.standard.breach(difficulties) == nil)
        #expect(countPerBand == [20, 20, 20, 20, 20])
        // Twenty levels per band, so the sums order as the means do: 1, 2, 3, 3, 4 by construction.
        for band in 1..<5 {
            #expect(sumActions[band] >= sumActions[band - 1], "mean actions fall at band \(band + 1): \(sumActions)")
        }
        #expect(sumActions == [20, 40, 60, 60, 80])
    }

    /// SC-R02G2302-001 for all 100 levels: the witness actions replayed on a play, then the run, win within the budget;
    /// the plan alone leaves the play playing.
    @Test func everyStoredWitnessWins() throws {
        for witness in try storedWitnesses() {
            let level: ErosionPainterLevel = witness.level
            let play: ErosionPainterPlay? = played(level, witness.actions)
            #expect(play?.stage == .won, "\(level.id) is not won by its witness")
            #expect((play?.actionsLeft ?? -1) >= 0)
            #expect(play?.actionsSpent == plan(witness).count)
            let before: ErosionPainterPlay? = played(level, plan(witness))
            #expect(before?.stage == .playing, "\(level.id) is not playing before its run")
            #expect(before?.report.wins == true, "\(level.id)")
        }
    }

    /// One stored witness per band decodes with full re-verification.
    @Test(arguments: [2, 22, 42, 62, 82])
    func aStoredWitnessPerBandVerifiesFully(number: Int) throws {
        let data: Data = try Data(contentsOf: witnessDirectory.appendingPathComponent(witnessName(number)))
        let witness: ErosionPainterWitness = try ErosionPainterWitness.decode(data)
        #expect(witness.number == number)
        #expect(witness.level.difficulty == ErosionPainterManifest.entries[number - 1].band)
        #expect(try storedWitness(number) == witness)
    }

    /// INV-06 (content), in group `group` (levels 5·group + 1 … 5·group + 5): every level has a witness that replays to
    /// a win within its budget, and its difficulty reflects the solver's actual work (work and arrangements searched
    /// below the plan equal the solver's run — the cached generation's when this process made it, else a fresh solver
    /// run — and its counterexample the solver's count at the depth below the plan). Neighbouring input, seed 2_527:
    /// one seeded witness of the group with one seeded edit — an action turned into another legal kind on its cell, a
    /// digest character or a difficulty count — is refused `r02-g23.witness` or `r02-g23.malformed`.
    @Test(arguments: Array(0..<20))
    func testErosionPainterContentBoundary(group: Int) throws {
        let all: [ErosionPainterWitness] = try storedWitnesses()
        let groupWitnesses: [ErosionPainterWitness] = Array(all[(5 * group)..<(5 * group + 5)])
        for witness in groupWitnesses {
            let level: ErosionPainterLevel = witness.level
            let play: ErosionPainterPlay? = played(level, witness.actions)
            #expect(play?.stage == .won && (play?.actionsSpent ?? Int.max) <= level.budget, "\(level.id)")
            let size: Int = ErosionPainterBandProfile.band(level.difficulty).plan
            let cached: ErosionPainterGeneratedLevel? = generatedCache.withLock { $0[witness.number] }
            let solution: ErosionPainterSolution = try #require(
                cached?.solution ?? ErosionPainterSolver.solve(level, maxDepth: size))
            #expect(solution.actions == witness.actions, "\(level.id)")
            #expect(witness.difficulty.work == solution.work, "\(level.id)")
            #expect(witness.difficulty.searchedBelow == solution.countsByDepth.reduce(0, +), "\(level.id)")
            #expect(witness.counterexample.arrangements == solution.countsByDepth[size - 1], "\(level.id)")
            #expect(witness.difficulty == ErosionPainterDifficulty(level: level, solution: solution),
                    "\(level.id)")
        }
        // Neighbouring input: a seeded witness of the group, a seeded edit.
        var random: SeededRandom = SeededRandom(seed: Self.neighbourSeed &+ UInt64(group))
        let witness: ErosionPainterWitness = groupWitnesses[random.index(below: groupWitnesses.count)]
        let kind: Int = random.index(below: 3)
        let edited: ErosionPainterWitness
        switch kind {
        case 0:
            // An action: one seeded plan action turned into another legal kind on its cell (a raise into a lower, a
            // lower or spillway into a raise, a rain into a rain on another rain site, else a raise on an editable
            // cell).
            var actions: [ErosionPainterAction] = plan(witness)
            let index: Int = random.index(below: actions.count)
            switch actions[index] {
            case .raise(let cell): actions[index] = .lower(cell)
            case .lower(let cell): actions[index] = .raise(cell)
            case .spillway(let cell): actions[index] = .raise(cell)
            case .rain(let cell):
                var used: Set<ErosionPainterCell> = []
                for action in actions { if case .rain(let site) = action { used.insert(site) } }
                var free: [ErosionPainterCell] = []
                for site in witness.level.rainSites ?? [] where site != cell && !used.contains(site) {
                    free.append(site)
                }
                if free.isEmpty {
                    actions[index] = .raise(try #require(witness.level.editable.first))
                } else {
                    actions[index] = .rain(free[random.index(below: free.count)])
                }
            case .clearRain, .run:
                Issue.record("\(witness.level.id): a plan action that is not a raise, lower, spillway or rain")
            }
            edited = ErosionPainterWitness(number: witness.number, level: witness.level, actions: actions + [.run],
                                              digests: witness.digests, fingerprints: witness.fingerprints,
                                              report: witness.report, counterexample: witness.counterexample,
                                              difficulty: witness.difficulty, skipped: witness.skipped)
        case 1:
            // A digest character: one seeded hex character of one seeded digest replaced by another.
            var digests: [String] = witness.digests
            let index: Int = random.index(below: digests.count)
            var characters: [Character] = Array(digests[index])
            let position: Int = random.index(below: characters.count)
            characters[position] = characters[position] == "0" ? "1" : "0"
            digests[index] = String(characters)
            edited = ErosionPainterWitness(number: witness.number, level: witness.level, actions: witness.actions,
                                              digests: digests, fingerprints: witness.fingerprints,
                                              report: witness.report, counterexample: witness.counterexample,
                                              difficulty: witness.difficulty, skipped: witness.skipped)
        default:
            // A difficulty count: the work, the arrangements searched below or the move space, one higher.
            let d: ErosionPainterDifficulty = witness.difficulty
            let which: Int = random.index(below: 3)
            let changed: ErosionPainterDifficulty = ErosionPainterDifficulty(
                witnessLength: d.witnessLength, canyonCells: d.canyonCells, boardCells: d.boardCells,
                ridges: d.ridges, basinCells: d.basinCells, editableCells: d.editableCells, rainSites: d.rainSites,
                moveSpace: d.moveSpace + (which == 2 ? 1 : 0), searchedBelow: d.searchedBelow + (which == 1 ? 1 : 0),
                work: d.work + (which == 0 ? 1 : 0), nearestMiss: d.nearestMiss)
            edited = ErosionPainterWitness(number: witness.number, level: witness.level, actions: witness.actions,
                                              digests: witness.digests, fingerprints: witness.fingerprints,
                                              report: witness.report, counterexample: witness.counterexample,
                                              difficulty: changed, skipped: witness.skipped)
        }
        #expect(edited != witness)
        do {
            _ = try ErosionPainterWitness.decode(edited.encoded())
            Issue.record("an edited witness of \(witness.level.id) (edit \(kind)) decodes")
        } catch {
            let code: String = error.reasonCode
            #expect(code == "r02-g23.witness" || code == "r02-g23.malformed",
                    "\(witness.level.id) edit \(kind): \(error)")
        }
        #expect(try ErosionPainterWitness.decode(witness.encoded()) == witness)
    }

    /// INV-12 (novelty): the mechanic is checked, not its name. Every witness is raise, lower, spillway and rain
    /// actions then `run`, and removing any one action of its plan makes the run fail. Neighbouring input, seed 2_527:
    /// dropping one seeded action of a sampled witness never wins.
    @Test func testErosionPainterNoveltyBoundary() throws {
        let witnesses: [ErosionPainterWitness] = try storedWitnesses()
        #expect(witnesses.count == 100)
        for witness in witnesses {
            let level: ErosionPainterLevel = witness.level
            let actions: [ErosionPainterAction] = plan(witness)
            #expect(actions.count == witness.actions.count - 1)
            for action in actions {
                var shaped: Bool = false
                switch action {
                case .raise, .lower, .spillway, .rain: shaped = true
                case .clearRain, .run: shaped = false
                }
                #expect(shaped, "\(level.id): \(action)")
            }
            #expect(witness.actions.last == .run)
            #expect(winsWithRun(level, actions), "\(level.id)")
            for index in 0..<actions.count {
                var reduced: [ErosionPainterAction] = actions
                reduced.remove(at: index)
                #expect(!winsWithRun(level, reduced), "\(level.id) still wins without action \(index + 1)")
            }
        }
        var random: SeededRandom = SeededRandom(seed: Self.neighbourSeed)
        for _ in 0..<20 {
            let witness: ErosionPainterWitness = witnesses[random.index(below: witnesses.count)]
            var actions: [ErosionPainterAction] = plan(witness)
            actions.remove(at: random.index(below: actions.count))
            #expect(!winsWithRun(witness.level, actions), "\(witness.level.id) wins with one action dropped")
        }
    }

    /// The witness files of group `group` (levels 5·group + 1 … 5·group + 5) equal the regenerated witnesses byte for
    /// byte (written only with EROSION_PAINTER_WRITE_WITNESSES=1). Each level is generated after the stored level
    /// before it, which its own group checks against its regeneration; every regenerated witness replays to a win
    /// within its budget.
    @Test(arguments: Array(0..<20))
    func witnessFilesMatchByteForByte(group: Int) throws {
        let write: Bool = ProcessInfo.processInfo.environment["EROSION_PAINTER_WRITE_WITNESSES"] == "1"
        if write { try FileManager.default.createDirectory(at: witnessDirectory, withIntermediateDirectories: true) }
        for number in (5 * group + 1)...(5 * group + 5) {
            let generated: ErosionPainterGeneratedLevel = try generatedLevel(number)
            #expect(generated.level.id == String(format: "erosion-painter-%03d", number))
            let witness: ErosionPainterWitness = ErosionPainterWitness(generated: generated)
            let replayed: ErosionPainterPlay? = played(witness.level, witness.actions)
            #expect(replayed?.stage == .won && (replayed?.actionsLeft ?? -1) >= 0, "\(witness.level.id)")
            let data: Data = witness.encoded()
            let url: URL = witnessDirectory.appendingPathComponent(witnessName(number))
            if write { try data.write(to: url) }
            let storedData: Data = try Data(contentsOf: url)
            #expect(storedData == data, "\(witnessName(number)) differs from the regenerated witness")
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
