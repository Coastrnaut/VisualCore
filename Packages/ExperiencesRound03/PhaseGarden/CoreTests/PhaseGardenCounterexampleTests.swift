// PhaseGardenCounterexampleTests — feature R03-G21-01 T-R03G2101-012 (agent D) (User Stories 3 and 5;
// SC-R03G2101-007; spec §Clarifications, §Certified fixture, §Counterexamples 1–3; contracts/phase-garden-core.md
// §Constraint form). The certified fixture and the three counterexamples, each checked twice: by the kernel
// (`PhaseGardenRun`, `PhaseGardenPlay`, `ProductSearch`, `RefutationChecker`) and by the independent evaluation of
// the shared fixtures (`IndependentGarden.run`, `allLoops`, `line`: its own `t % loop` and a literal fixed-point bloom
// closure), over every reachable loop and every full assignment of the constraint form. The rejected rule variants
// (no cascade, excess growth carried past the reset, hold 0, more stamina) come from the independent evaluation's
// options, never from the kernel.
//
// `r03-g21-fx-small`: the start `010101` is `wilted(8, 2)` with 18 moves (flower 0 blooms alone at tick 6, its one
// allowed lone bloom; flower 2, stamina 0, alone at tick 8); 4,096 reachable loops, the farthest 6 edits away,
// 19 / 154 / 694 / 1,909 within 1 / 2 / 3 / 4 edits; exactly 68 sync (46 at tick 7, 22 at tick 8) and 4,028 wilt;
// the nearest `020202` (`synced(8)`) at 3 edits by 6 shortest sequences, then 16, 33 and 18 syncing loops at 4, 5 and
// 6 edits; `ProductSearch` finds the 68 solutions (its work and dead ends are read from the first run); a rule without
// the cascade syncs 42.
// Counterexample 1 `r03-g21-cx-cascade`: 9 loops, only `22` syncs (`synced(3)`: flower 0 blooms and its pollen pushes
// flower 1 into bloom in the same tick), 2 edits by 2 sequences; the start is `wilted(3, 0)`; no cascade syncs none,
// carried excess syncs 2 (`20`, `22`).
// Counterexample 2 `r03-g21-cx-wilt`: all 9 loops `wilted(1, 1)`; the exhaustive search finds 0 solutions (the root
// violates nothing, each of its 3 children wilts at tick 1: 3 dead ends on constraint 1) and the refutation checks;
// a commit reports `impossible`; with stamina [2, 1] `00` syncs at 3 and `12` at 2.
// Counterexample 3 `r03-g21-cx-late`: 9 loops, none syncs: `00`, `12`, `21` sync too late for the hold (`unsynced`),
// 6 wilt; the start is `unsynced`; the search ends with 0 solutions (3 dead ends on 0, 6 on 1); with hold 0 those 3
// sync (`00` at 6, `12` and `21` at 4).
// Every number was confirmed by the independent Python model of the lead (research S7) and a second replica by agent
// D on 2026-12-23. Explicit types, plain loops; every case runs in well under a second.
//
// ASSUMPTIONS (agent A's fixtures, binding names of the brief): `IndependentGarden.run(_:_:…)` takes the whole loop's
// values (one per slot); its ticks are either 0 … horizon or 1 … horizon (both accepted, compared by offset) with
// `bloomedSet` compared as a sorted list; `allLoops(_:)` gives the whole values of every loop; `line(_:)` the digits.
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import PhaseGardenCore

@Suite struct PhaseGardenCounterexampleTests {
    typealias Run = PhaseGardenRun
    typealias Level = PhaseGardenLevel
    typealias Play = PhaseGardenPlay
    typealias Fixture = PhaseGardenFixtures

    /// The fixture search's work units: "RECORD" until the first host run is read and checked (research S4).
    static let pinnedSmallWork: String = "5033"

    /// The fixture search's dead ends per constraint (`<constraint>:<count>` joined by `,`): "RECORD" until the first
    /// host run is read and checked.
    static let pinnedSmallDeadEnds: String = "1:3707"

    /// The nearest syncing loop's phases per tick 0 … 7 (spec, User Story 3, scenario 1).
    static let solutionPhases: [[Int]] = [
        [0, 0, 1], [1, 1, 2], [2, 3, 3], [3, 4, 4], [4, 6, 5], [5, 7, 6], [6, 9, 7], [7, 10, 8],
    ]

    /// Counterexample 1's physical judgement per loop.
    static let cascadeTexts: [String: String] = [
        "00": "wilted:3:0", "01": "wilted:2:0", "02": "wilted:3:0", "10": "wilted:2:0", "11": "wilted:2:0",
        "12": "wilted:2:0", "20": "wilted:3:0", "21": "wilted:2:0", "22": "synced:3",
    ]

    /// Counterexample 3's physical judgement per loop.
    static let lateTexts: [String: String] = [
        "00": "unsynced", "01": "wilted:5:1", "02": "wilted:5:1", "10": "wilted:5:1", "11": "wilted:5:1",
        "12": "unsynced", "20": "wilted:4:1", "21": "unsynced", "22": "wilted:3:1",
    ]

    // MARK: - Rule variants, from the independent evaluation's options

    /// The loops of `states` (as `<line> <judgement text>`, ascending) that a variant judgement syncs.
    static func variantSyncs(_ level: Level, _ states: [GustLoop], cascade: Bool = true, carry: Bool = false,
                             hold: Int? = nil, stamina: [Int]? = nil) -> [String] {
        var result: [String] = []
        for state in states {
            let text: String = IndependentGarden.run(level, state.values, cascade: cascade, carry: carry,
                                                     hold: hold, stamina: stamina).judgement
            if text.hasPrefix("synced:") { result.append(state.line + " " + text) }
        }
        result.sort()
        return result
    }

    // MARK: - Helpers

    /// The constraint-form values of `gusts` in `domainSizes` order: the value of every free slot in order.
    static func values(_ level: Level, _ gusts: GustLoop) -> [Int] {
        var result: [Int] = []
        for slot in level.freeSlots {
            result.append(slot < gusts.values.count ? gusts.values[slot] : 0)
        }
        return result
    }

    /// The loop of `values`, recording an issue when the kernel refuses them.
    static func gusts(_ level: Level, _ values: [Int]) -> GustLoop {
        guard let result = Run.gusts(level, values: values) else {
            Issue.record("gusts(values: \(values)) refused")
            return level.startGusts
        }
        return result
    }

    /// The loop of `line` (one digit per slot).
    static func loop(_ line: String) -> GustLoop {
        var values: [Int] = []
        for character in line { values.append(Int(String(character)) ?? -1) }
        return GustLoop(values: values)
    }

    /// Whether `judgement` is `synced`.
    static func isSynced(_ judgement: BloomJudgement) -> Bool {
        if case .synced = judgement { return true }
        return false
    }

    /// Breadth-first search over `moves` / `applied` from the start: the loops in visit order, each reachable loop's
    /// depth and the number of shortest edit sequences reaching it.
    static func shortestPaths(_ level: Level) -> (order: [GustLoop], depths: [GustLoop: Int],
                                                  paths: [GustLoop: Int]) {
        let start: GustLoop = level.startGusts
        var order: [GustLoop] = [start]
        var depths: [GustLoop: Int] = [start: 0]
        var paths: [GustLoop: Int] = [start: 1]
        var head: Int = 0
        while head < order.count {
            let state: GustLoop = order[head]
            head += 1
            let depth: Int = depths[state] ?? 0
            let count: Int = paths[state] ?? 0
            for edit in Run.moves(level, state) {
                guard let next = Run.applied(level, state, edit) else {
                    Issue.record("listed edit refused: \(edit)")
                    continue
                }
                if let known = depths[next] {
                    if known == depth + 1 { paths[next, default: 0] += count }
                } else {
                    depths[next] = depth + 1
                    paths[next] = count
                    order.append(next)
                }
            }
        }
        return (order, depths, paths)
    }

    /// The constraint a full prefix violates first under the contract: none when synced, 1 when wilted, 0 when
    /// unsynced.
    static func expectedViolation(_ judgement: BloomJudgement) -> Int? {
        switch judgement {
        case .synced: return nil
        case .wilted: return 1
        case .unsynced: return 0
        case .impossible:
            Issue.record("a physical judgement reported impossible")
            return nil
        }
    }

    /// Compares the kernel's readout of `state` with the independent run, tick by tick (phases, the bloomed flowers
    /// as a sorted list, the lone counts); returns the number of differences, each recorded.
    static func tickDifferences(_ level: Level, _ state: GustLoop, _ readout: BloomReadout,
                                _ plain: [IndependentGarden.Tick]) -> Int {
        let offset: Int = readout.ticks.count - plain.count
        if offset != 0 && offset != 1 {
            Issue.record("\(state.line): \(readout.ticks.count) kernel ticks, \(plain.count) independent ticks")
            return 1
        }
        var differences: Int = 0
        for index in 0..<plain.count {
            let entry: BloomTick = readout.ticks[index + offset]
            let row: IndependentGarden.Tick = plain[index]
            let bloomed: [Int] = entry.bloomed.sorted()
            let expected: [Int] = row.bloomedSet.sorted()
            if entry.phases != row.phases || bloomed != expected || entry.lone != row.lone {
                differences += 1
                Issue.record("\(state.line) tick \(entry.tick) differs from the independent run")
            }
        }
        return differences
    }

    /// Checks every reachable loop of `level`: the readout covers ticks 0 … horizon and equals the independent run;
    /// the physical judgement's text equals the independent judgement and the readout's; `judge` is `impossible`
    /// exactly on a certified level; `gusts(values:)` round-trips; the full-prefix `firstViolation` follows the
    /// contract (nil when synced, 1 when wilted, 0 when unsynced) and `violates` is true exactly for it; the
    /// independent `allLoops` lists the same loops. Returns the physical judgements.
    static func judged(_ level: Level) -> [GustLoop: BloomJudgement] {
        let search: (order: [GustLoop], depths: [GustLoop: Int],
                     paths: [GustLoop: Int]) = Self.shortestPaths(level)
        var plainLines: Set<String> = []
        for values in IndependentGarden.allLoops(level) { plainLines.insert(IndependentGarden.line(values)) }
        var kernelLines: Set<String> = []
        for state in search.order { kernelLines.insert(state.line) }
        #expect(plainLines == kernelLines)
        var result: [GustLoop: BloomJudgement] = [:]
        var differences: Int = 0
        for state in search.order {
            let line: String = state.line
            let readout: BloomReadout = Run.readout(level, state)
            let plain: (ticks: [IndependentGarden.Tick], judgement: String) = IndependentGarden.run(level,
                                                                                                    state.values)
            if readout.ticks.count != level.horizon + 1 {
                differences += 1
                Issue.record("\(line): \(readout.ticks.count) ticks")
            }
            differences += Self.tickDifferences(level, state, readout, plain.ticks)
            let physical: BloomJudgement = Run.physicalJudge(level, state)
            if physical.canonicalText != plain.judgement || readout.judgement != physical {
                differences += 1
                Issue.record("\(line): \(physical.canonicalText) against \(plain.judgement)")
            }
            let judgement: BloomJudgement = Run.judge(level, state)
            let expectedJudgement: BloomJudgement = level.certifiedImpossible ? .impossible : physical
            #expect(judgement == expectedJudgement, "\(line)")
            let values: [Int] = Self.values(level, state)
            #expect(Run.gusts(level, values: values) == state, "\(line)")
            let expected: Int? = Self.expectedViolation(physical)
            let violation: Int? = Run.firstViolation(level, prefix: values)
            #expect(violation == expected, "\(line)")
            for constraint in 0..<Run.constraintCount(level) {
                let violates: Bool = Run.violates(level, prefix: values, constraint: constraint)
                #expect(violates == (expected == constraint), "\(line) constraint \(constraint)")
            }
            result[state] = physical
        }
        #expect(differences == 0, "\(level.id)")
        return result
    }

    /// How often each kind of outcome occurs: `synced`, `wilted` or `unsynced`.
    static func kinds(_ judgements: [GustLoop: BloomJudgement]) -> [String: Int] {
        var result: [String: Int] = [:]
        for judgement in judgements.values {
            switch judgement {
            case .synced:
                result["synced", default: 0] += 1
            case .wilted:
                result["wilted", default: 0] += 1
            case .unsynced:
                result["unsynced", default: 0] += 1
            case .impossible:
                Issue.record("a physical judgement reported impossible")
            }
        }
        return result
    }

    /// The loops whose physical judgement is synced, as `<line> <judgement text>`, ascending.
    static func syncedLines(_ judgements: [GustLoop: BloomJudgement]) -> [String] {
        var result: [String] = []
        for (state, judgement) in judgements where Self.isSynced(judgement) {
            result.append(state.line + " " + judgement.canonicalText)
        }
        result.sort()
        return result
    }

    /// The judgement text of every loop, keyed by its line.
    static func textsByLine(_ judgements: [GustLoop: BloomJudgement]) -> [String: String] {
        var result: [String: String] = [:]
        for (state, judgement) in judgements { result[state.line] = judgement.canonicalText }
        return result
    }

    /// Every full assignment of the constraint form, in odometer order (last variable fastest): the kernel's
    /// `firstViolation` equals the contract's reading of the independent judgement on each; returns the assignments
    /// that violate nothing.
    static func bruteForce(_ level: Level) -> [[Int]] {
        let sizes: [Int] = Run.domainSizes(level)
        var result: [[Int]] = []
        var values: [Int] = Array(repeating: 0, count: sizes.count)
        var disagreements: Int = 0
        while true {
            let kernel: Int? = Run.firstViolation(level, prefix: values)
            let state: GustLoop = Self.gusts(level, values)
            let text: String = IndependentGarden.run(level, state.values).judgement
            var plain: Int? = 0
            if text.hasPrefix("synced:") { plain = nil }
            if text.hasPrefix("wilted:") { plain = 1 }
            if kernel != plain {
                disagreements += 1
                Issue.record("\(values): kernel \(String(describing: kernel)), independent \(text)")
            }
            if kernel == nil { result.append(values) }
            var position: Int = sizes.count - 1
            while position >= 0 && values[position] + 1 >= sizes[position] {
                values[position] = 0
                position -= 1
            }
            if position < 0 { break }
            values[position] += 1
        }
        #expect(disagreements == 0, "\(level.id)")
        return result
    }

    /// The search's work, solutions, dead ends per constraint and kept entries.
    struct SearchResult {
        let work: Int
        let solutions: [[Int]]
        let deadEnds: [Int: Int]
        let entries: [RefutationEntry]
    }

    /// An exhaustive `ProductSearch` with the constraint form `Run.firstViolation`, its refutation checked by
    /// `RefutationChecker` against `violates` and the kernel's physical judgement, its solutions compared with the
    /// brute-force enumeration of every full assignment.
    static func searchAndVerify(_ level: Level) throws -> SearchResult {
        let sizes: [Int] = Run.domainSizes(level)
        var found: [[Int]] = []
        let outcome: ProductSearchOutcome = try ProductSearch.run(
            domainSizes: sizes, budget: 100_000, keepLimit: 10_000,
            violated: { (prefix: [Int]) -> Int? in Run.firstViolation(level, prefix: prefix) },
            onSolution: { (setting: [Int]) -> Void in found.append(setting) })
        #expect(outcome.finished)
        #expect(outcome.solutionCount == found.count)
        #expect(Self.bruteForce(level) == found)
        guard let refutation = outcome.refutation else {
            Issue.record("the search kept no refutation")
            return SearchResult(work: outcome.work, solutions: found, deadEnds: [:], entries: [])
        }
        #expect(refutation.solutions == found)
        var deadEnds: [Int: Int] = [:]
        for entry in refutation.entries {
            if case .deadEnd(_, let constraint) = entry { deadEnds[constraint, default: 0] += 1 }
        }
        let solutions: Int = try RefutationChecker.verify(
            refutation,
            violates: { (prefix: [Int], constraint: Int) -> Bool in
                Run.violates(level, prefix: prefix, constraint: constraint)
            },
            solves: { (values: [Int]) -> Bool in
                guard let gusts = Run.gusts(level, values: values) else { return false }
                return Self.isSynced(Run.physicalJudge(level, gusts))
            })
        #expect(solutions == found.count)
        return SearchResult(work: outcome.work, solutions: found, deadEnds: deadEnds, entries: refutation.entries)
    }

    /// `deadEnds` as `<constraint>:<count>` joined by `,`, constraints ascending.
    static func deadEndText(_ deadEnds: [Int: Int]) -> String {
        var parts: [String] = []
        for constraint in deadEnds.keys.sorted() { parts.append("\(constraint):\(deadEnds[constraint] ?? 0)") }
        return parts.joined(separator: ",")
    }

    /// Applies `actions` to a fresh play of `level`, recording any rejection; returns the play.
    static func played(_ level: Level, _ actions: [PhaseGardenAction]) -> Play {
        var play: Play = Play(level: level)
        for action in actions {
            if case let .failure(rejection) = play.apply(action) {
                Issue.record("\(action) rejected: \(rejection.reason)")
            }
        }
        return play
    }

    // MARK: - r03-g21-fx-small

    @Test func smallFixtureStartWiltsAtTickEightWithEighteenMoves() throws {
        let level: Level = try Fixture.fxSmall()
        #expect(level.id == "r03-g21-fx-small")
        #expect(!level.certifiedImpossible)
        let start: GustLoop = level.startGusts
        #expect(start.line == "010101")
        #expect(Run.moves(level, start).count == 18)
        #expect(Run.judge(level, start) == .wilted(tick: 8, flower: 2))
        #expect(IndependentGarden.run(level, start.values).judgement == "wilted:8:2")
        // Flower 0 blooms alone at tick 6 (its one allowed lone bloom); flower 2 (stamina 0) alone at tick 8.
        let readout: BloomReadout = Run.readout(level, start)
        #expect(readout.ticks.count == 25)
        #expect(readout.ticks[6].bloomed == [0])
        #expect(readout.ticks[6].lone == [1, 0, 0])
        #expect(readout.ticks[8].bloomed == [2])
        #expect(readout.ticks[8].lone == [1, 0, 1])
        for tick in 1...5 { #expect(readout.ticks[tick].bloomed.isEmpty, "tick \(tick)") }
        #expect(readout.ticks[7].bloomed.isEmpty)
        let play: Play = Self.played(level, [.commit(tick: 1)])
        #expect(play.outcome.canonicalText == "failedCommit:wilted:8:2")
        #expect(!play.outcome.hasEnded)
    }

    @Test func smallFixtureSyncsExactlySixtyEightOfFourThousandNinetySixLoops() throws {
        let level: Level = try Fixture.fxSmall()
        let judgements: [GustLoop: BloomJudgement] = Self.judged(level)
        #expect(judgements.count == 4_096)
        let expectedKinds: [String: Int] = ["synced": 68, "wilted": 4_028]
        #expect(Self.kinds(judgements) == expectedKinds)
        var atSeven: Int = 0
        var atEight: Int = 0
        for judgement in judgements.values {
            if judgement == .synced(tick: 7) { atSeven += 1 }
            if judgement == .synced(tick: 8) { atEight += 1 }
        }
        #expect(atSeven == 46)
        #expect(atEight == 22)
        // The nearest syncing loop's run (User Story 3, scenario 1): all three bloom together at tick 8.
        let solution: GustLoop = Self.loop("020202")
        let readout: BloomReadout = Run.readout(level, solution)
        #expect(readout.judgement == .synced(tick: 8))
        for tick in 0..<Self.solutionPhases.count {
            #expect(readout.ticks[tick].phases == Self.solutionPhases[tick], "tick \(tick)")
            #expect(readout.ticks[tick].bloomed.isEmpty, "tick \(tick)")
        }
        #expect(readout.ticks[8].bloomed == [0, 1, 2])
        #expect(readout.ticks[8].phases == [0, 0, 0])
        // No flower blooms alone during the hold to tick 12.
        for tick in 9...12 {
            #expect(readout.ticks[tick].bloomed.isEmpty, "tick \(tick)")
            #expect(readout.ticks[tick].lone == [0, 0, 0], "tick \(tick)")
        }
    }

    @Test func smallFixtureFewestEditsIsThreeWithSixShortestSequences() throws {
        let level: Level = try Fixture.fxSmall()
        #expect(level.budget == 6)
        let search: (order: [GustLoop], depths: [GustLoop: Int],
                     paths: [GustLoop: Int]) = Self.shortestPaths(level)
        #expect(search.order.count == 4_096)
        var farthest: Int = 0
        var within: [Int] = Array(repeating: 0, count: 7)
        for depth in search.depths.values {
            farthest = max(farthest, depth)
            for limit in 0..<within.count where depth <= limit { within[limit] += 1 }
        }
        #expect(farthest == 6)
        let expectedWithin: [Int] = [1, 19, 154, 694, 1_909, 3_367, 4_096]
        #expect(within == expectedWithin)
        // The syncing loops by distance: 1 at 3 edits, then 16, 33 and 18.
        var syncing: [Int] = Array(repeating: 0, count: 7)
        for state in search.order {
            let depth: Int = search.depths[state] ?? -1
            if depth >= 0 && depth < 7 && Self.isSynced(Run.physicalJudge(level, state)) { syncing[depth] += 1 }
        }
        let expectedSyncing: [Int] = [0, 0, 0, 1, 16, 33, 18]
        #expect(syncing == expectedSyncing)
        let solution: GustLoop = Self.loop("020202")
        #expect(search.depths[solution] == 3)
        #expect(search.paths[solution] == 6)
        let play: Play = Self.played(level, [
            .setGust(slot: "s1", flower: "f1", tick: 1), .setGust(slot: "s3", flower: "f1", tick: 2),
            .setGust(slot: "s5", flower: "f1", tick: 3), .commit(tick: 4)])
        #expect(play.gusts == solution)
        #expect(play.edits == 3)
        #expect(play.outcome.canonicalText == "solved")
    }

    @Test func smallFixtureProductSearchFindsTheSixtyEightSolutions() throws {
        let level: Level = try Fixture.fxSmall()
        let sizes: [Int] = Array(repeating: 4, count: 6)
        #expect(Run.domainSizes(level) == sizes)
        #expect(Run.constraintCount(level) == 2)
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions.count == 68)
        var lines: [String] = []
        for setting in result.solutions { lines.append(Self.gusts(level, setting).line) }
        var expectedLines: [String] = []
        for state in Self.shortestPaths(level).order where Self.isSynced(Run.physicalJudge(level, state)) {
            expectedLines.append(state.line)
        }
        #expect(lines.sorted() == expectedLines.sorted())
        #expect(lines.contains("020202"))
        // Work units and dead ends: read from the first run, never predicted (tasks, lessons).
        let deadEnds: String = Self.deadEndText(result.deadEnds)
        print("PhaseGardenCounterexampleTests fx-small search: work \(result.work), dead ends \(deadEnds)")
        checkPin("fx-small-search-work", String(result.work), Self.pinnedSmallWork)
        checkPin("fx-small-search-dead-ends", deadEnds, Self.pinnedSmallDeadEnds)
    }

    @Test func smallFixtureWithoutTheCascadeSyncsFortyTwo() throws {
        let level: Level = try Fixture.fxSmall()
        let order: [GustLoop] = Self.shortestPaths(level).order
        #expect(order.count == 4_096)
        let noCascade: [String] = Self.variantSyncs(level, order, cascade: false)
        #expect(noCascade.count == 42)
        let real: [String] = Self.variantSyncs(level, order)
        #expect(real.count == 68)
        // Every loop the no-cascade rule syncs syncs with the cascade too (checked by the model: 42 of the 68).
        var realLines: Set<String> = []
        for entry in real { realLines.insert(String(entry.prefix(6))) }
        var outside: Int = 0
        for entry in noCascade where !realLines.contains(String(entry.prefix(6))) { outside += 1 }
        #expect(outside == 0)
    }

    // MARK: - Counterexample 1: pollen cascades within a tick

    @Test func cascadeSyncsExactlyOneOfNineLoops() throws {
        let level: Level = try Fixture.cxCascade()
        #expect(level.id == "r03-g21-cx-cascade")
        #expect(!level.certifiedImpossible)
        #expect(Run.domainSizes(level) == [3, 3])
        let start: GustLoop = level.startGusts
        #expect(start.line == "00")
        #expect(Run.physicalJudge(level, start) == .wilted(tick: 3, flower: 0))
        #expect(IndependentGarden.run(level, start.values).judgement == "wilted:3:0")
        let judgements: [GustLoop: BloomJudgement] = Self.judged(level)
        #expect(judgements.count == 9)
        #expect(Self.syncedLines(judgements) == ["22 synced:3"])
        #expect(Self.textsByLine(judgements) == Self.cascadeTexts)
        // At tick 3 flower 0 blooms and its pollen pushes flower 1 into bloom in the same tick.
        let solution: GustLoop = Self.loop("22")
        let readout: BloomReadout = Run.readout(level, solution)
        #expect(readout.judgement == .synced(tick: 3))
        #expect(readout.ticks[1].bloomed == [1])
        #expect(readout.ticks[2].phases == [5, 2])
        #expect(readout.ticks[3].bloomed == [0, 1])
        #expect(readout.ticks[3].phases == [0, 0])
        let search: (order: [GustLoop], depths: [GustLoop: Int],
                     paths: [GustLoop: Int]) = Self.shortestPaths(level)
        #expect(search.depths[solution] == 2)
        #expect(search.paths[solution] == 2)
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions == [[2, 2]])
        print("PhaseGardenCounterexampleTests cx-cascade search: work \(result.work), "
              + "dead ends \(Self.deadEndText(result.deadEnds))")
        let play: Play = Self.played(level, [
            .setGust(slot: "s0", flower: "f1", tick: 1), .setGust(slot: "s1", flower: "f1", tick: 2),
            .commit(tick: 3)])
        #expect(play.edits == 2)
        #expect(play.outcome.canonicalText == "solved")
    }

    @Test func cascadeRuleVariants() throws {
        let level: Level = try Fixture.cxCascade()
        let order: [GustLoop] = Self.shortestPaths(level).order
        #expect(order.count == 9)
        // Without the cascade no loop syncs; carrying excess growth past the reset syncs a second loop.
        let noCascade: [String] = Self.variantSyncs(level, order, cascade: false)
        #expect(noCascade.isEmpty)
        let carry: [String] = Self.variantSyncs(level, order, carry: true)
        #expect(carry == ["20 synced:3", "22 synced:3"])
    }

    // MARK: - Counterexample 2: lone blooms wilt (SC-R03G2101-007)

    @Test func wiltWiltsAllNineLoopsAtTickOne() throws {
        let level: Level = try Fixture.cxWilt()
        #expect(level.id == "r03-g21-cx-wilt")
        #expect(level.certifiedImpossible)
        #expect(Run.domainSizes(level) == [3, 3])
        let judgements: [GustLoop: BloomJudgement] = Self.judged(level)
        #expect(judgements.count == 9)
        #expect(Self.syncedLines(judgements).isEmpty)
        for (state, judgement) in judgements {
            #expect(judgement == .wilted(tick: 1, flower: 1), "\(state.line)")
            let readout: BloomReadout = Run.readout(level, state)
            #expect(readout.ticks[1].bloomed == [1], "\(state.line)")
        }
    }

    @Test func wiltProductSearchFindsNothingAndTheRefutationHolds() throws {
        let level: Level = try Fixture.cxWilt()
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions.isEmpty)
        // The root decides nothing (tick 0 uses the undecided slot 0); each child wilts at tick 1.
        #expect(Run.firstViolation(level, prefix: []) == nil)
        for value in 0...2 {
            #expect(Run.firstViolation(level, prefix: [value]) == 1, "\(value)")
            #expect(Run.violates(level, prefix: [value], constraint: 1), "\(value)")
            #expect(!Run.violates(level, prefix: [value], constraint: 0), "\(value)")
        }
        #expect(result.deadEnds == [1: 3])
        let expectedEntries: [RefutationEntry] = [
            .deadEnd(prefix: [0], constraint: 1), .deadEnd(prefix: [1], constraint: 1),
            .deadEnd(prefix: [2], constraint: 1),
        ]
        #expect(result.entries == expectedEntries)
        print("PhaseGardenCounterexampleTests cx-wilt search: work \(result.work)")
    }

    @Test func wiltCertifiedImpossibleCommitReportsImpossible() throws {
        let level: Level = try Fixture.cxWilt()
        let start: GustLoop = level.startGusts
        #expect(Run.judge(level, start) == .impossible)
        #expect(Run.physicalJudge(level, start) == .wilted(tick: 1, flower: 1))
        let play: Play = Self.played(level, [.commit(tick: 1)])
        #expect(play.outcome.canonicalText == "impossible")
        #expect(play.outcome.hasEnded)
        // `certifiedImpossible` is not a constraint: the start's full prefix fails on the wilt alone.
        let values: [Int] = Self.values(level, start)
        #expect(values == [0, 0])
        #expect(Run.firstViolation(level, prefix: values) == 1)
        #expect(!Run.violates(level, prefix: values, constraint: 0))
        #expect(Run.violates(level, prefix: values, constraint: 1))
    }

    @Test func wiltWithMoreStaminaWouldSyncTwo() throws {
        let level: Level = try Fixture.cxWilt()
        #expect(level.stamina == [1, 0])
        let order: [GustLoop] = Self.shortestPaths(level).order
        let stronger: [String] = Self.variantSyncs(level, order, stamina: [2, 1])
        #expect(stronger == ["00 synced:3", "12 synced:2"])
    }

    // MARK: - Counterexample 3: the hold must fit the horizon

    @Test func lateSyncsNoneOfNineLoops() throws {
        let level: Level = try Fixture.cxLate()
        #expect(level.id == "r03-g21-cx-late")
        #expect(level.certifiedImpossible)
        #expect(Run.domainSizes(level) == [3, 3])
        let start: GustLoop = level.startGusts
        #expect(Run.physicalJudge(level, start) == .unsynced)
        #expect(IndependentGarden.run(level, start.values).judgement == "unsynced")
        let judgements: [GustLoop: BloomJudgement] = Self.judged(level)
        #expect(judgements.count == 9)
        #expect(Self.syncedLines(judgements).isEmpty)
        let expectedKinds: [String: Int] = ["unsynced": 3, "wilted": 6]
        #expect(Self.kinds(judgements) == expectedKinds)
        #expect(Self.textsByLine(judgements) == Self.lateTexts)
        // `00` blooms together at tick 6: too late for a hold of 3 within a horizon of 6.
        let readout: BloomReadout = Run.readout(level, start)
        #expect(readout.ticks.count == 7)
        #expect(readout.ticks[6].bloomed.sorted() == [0, 1])
        let play: Play = Self.played(level, [.commit(tick: 1)])
        #expect(play.outcome.canonicalText == "impossible")
        let result: SearchResult = try Self.searchAndVerify(level)
        #expect(result.solutions.isEmpty)
        #expect(result.deadEnds == [0: 3, 1: 6])
        print("PhaseGardenCounterexampleTests cx-late search: work \(result.work)")
    }

    @Test func lateWithHoldZeroWouldSyncThree() throws {
        let level: Level = try Fixture.cxLate()
        #expect(level.hold == 3)
        let order: [GustLoop] = Self.shortestPaths(level).order
        let noHold: [String] = Self.variantSyncs(level, order, hold: 0)
        #expect(noHold == ["00 synced:6", "12 synced:4", "21 synced:4"])
    }
}
