// AuroraGeodePuzzleTests — feature R03-G23-01 T-R03G2301-013 (agent E) (User Story 5; SC-R03G2301-006; research
// S5; contracts/aurora-geode-core.md). Aurora Geode as a puzzle contract: the rules id and start; the moves in their
// fixed order (`AuroraGeodeCrystal.moves`: every free source in order, turns to aims 0 … 7 with the current aim
// skipped, then steps along 0 … 7 to an interior point no other source holds; 23 at the start of
// `r03-g23-fx-small`, 19 … 26 over its 5,760 reachable settings; 15 at the start of `r03-g23-locked`, whose locked
// source 0 keeps its stored values, 10 … 15 over its 144); `apply` returns nil exactly where the play refuses the edit
// (an unknown source, a value outside 0 … 7, a locked source, an unchanged aim, a step outside the crystal or onto
// another source) and otherwise gives the play's setting (the budget belongs to the play, not to the rules);
// `isSolved` equals "`physicalJudge` is solved" and the independent judgement on every reachable setting of the
// fixture (2 of 5,760: `3.1/3,2.1/5` and `2.1/5,3.1/3`) and of the eight other levels with a judgement digest; the
// test's own breadth-first search finds both solving settings 4 edits away by 24 shortest sequences each, the
// farthest setting 6 edits away and 1 / 24 / 223 / 1,038 / 2,764 / 4,878 / 5,760 settings within 0 … 6 edits
// (cumulative, the start included: Analyze amendment A2); `PuzzleValidator.certify` of a `PuzzleLevel` with
// uniqueness `.none`, `FairnessBudget(maxLength: 4)` and the 4-edit witness (s1 step 4, s0 step 6, s0 step 6, s0
// turn 3) gives `valid` with shortest 4, 2 solved states, 2 shortest paths (both saturated) and branching 26
// (SC-R03G2301-006); `.goal` and `.solution` give `notUnique` (the mirror solution `2.1/5,3.1/3`, reached by s1 turn
// 3, s0 step 5, s0 step 6, s0 turn 5); an illegal move is named and a witness that does not solve is refused.
//
// NOTE for the lead (explored count, research S5): `explored` is the number of settings the validator discovers
// within `maxLength` edits (solved settings are counted but not expanded; both lie at depth 4, so none is cut off
// below). The model gives 2,764 settings within 4 edits; the value is printed and read from the first host run through
// `checkPin("explored-4", …, "RECORD")` and compared with 2,764 there (soft: printed with the model value, bounded by
// 2,764); a difference is traced, not pinned blindly.
//
// Every number was produced by the lead's independent Python model (model.py, levels.py, facts.py) on 2026-12-23.
// Explicit types, plain loops; every case runs in well under a second.
//
// ASSUMPTIONS (agent B's fixtures, drafts/FIXTURES_API.md): `AuroraGeodeFixtures.fxSmall()`, `.cxOpposite()`,
// `.cxSpill()`, `.cxCollide()`, `.solo()`, `.locked()`, `.plain()`, `.bevels()`, `.tight()` throw `AuroraGeodeError`;
// `AuroraGeodeReference.judgeText(_:_:)` gives the physical canonical text, `.isInterior(_:x:y:)` the interior test,
// `.successors(_:_:)` the settings in move order, `.reachable(_:)` the edit distances, `.shortestCount(_:to:)` the
// shortest sequences; `AuroraGeodeFixtures.setting(_:)` parses a setting line; `checkPin(_:_:_:)` takes (label,
// actual, pinned).
import Foundation
import Testing
import VisualCoreMath
import VisualCoreSimulation
@testable import AuroraGeodeCore

@Suite struct AuroraGeodePuzzleTests {
    typealias Puzzle = AuroraGeodePuzzle
    typealias Level = AuroraGeodeLevel
    typealias Crystal = AuroraGeodeCrystal
    typealias Play = AuroraGeodePlay
    typealias Fixture = AuroraGeodeFixtures
    typealias Reference = AuroraGeodeReference

    /// The validator's explored count on fx-small at maxLength 4: "RECORD" until the first host run is compared with
    /// the model's 2,764 (file header); then the lead pins it.
    static let pinnedExploredFour: String = "2764"

    /// The model's number of settings within 4 edits of the fixture's start (the start included).
    static let modelExplored: Int = 2_764

    /// The edit turning `source` to aim `aim`.
    static func turn(_ source: Int, _ aim: Int) -> AuroraGeodeEdit {
        AuroraGeodeEdit(source: source, kind: .turn, direction: aim)
    }

    /// The edit stepping `source` one point along compass direction `direction`.
    static func step(_ source: Int, _ direction: Int) -> AuroraGeodeEdit {
        AuroraGeodeEdit(source: source, kind: .step, direction: direction)
    }

    /// The fx-small solving setting the witness reaches.
    static let smallSolution: String = "3.1/3,2.1/5"

    /// The mirror solving setting (the same two fans, the sources swapped).
    static let mirrorSolution: String = "2.1/5,3.1/3"

    /// The fx-small witness written out: s1 step W, s0 step S twice, s0 turn to aim 3.
    static let witness: [AuroraGeodeEdit] = [step(1, 4), step(0, 6), step(0, 6), turn(0, 3)]

    /// The mirror witness: s1 turn to aim 3, s0 step SW, s0 step S, s0 turn to aim 5.
    static let mirrorWitness: [AuroraGeodeEdit] = [turn(1, 3), step(0, 5), step(0, 6), turn(0, 5)]

    /// The play action of `edit` on `tick`, with the canonical source id `s<k>` (also out of range: `s-1`, `s<n>`).
    static func action(_ edit: AuroraGeodeEdit, tick: Int) -> AuroraGeodeAction {
        switch edit.kind {
        case .turn:
            return .turn(source: "s\(edit.source)", aim: edit.direction, tick: tick)
        case .step:
            return .step(source: "s\(edit.source)", direction: edit.direction, tick: tick)
        }
    }

    /// Whether `judgement` is `solved`.
    static func isSolvedJudgement(_ judgement: AuroraGeodeJudgement) -> Bool {
        if case .solved = judgement { return true }
        return false
    }

    /// Every setting reachable from the start by breadth-first search in move order, in discovery order.
    static func reachable(_ puzzle: Puzzle) -> [AuroraGeodeSetting] {
        var seen: Set<AuroraGeodeSetting> = [puzzle.start]
        var queue: [AuroraGeodeSetting] = [puzzle.start]
        var head: Int = 0
        while head < queue.count {
            let state: AuroraGeodeSetting = queue[head]
            head += 1
            for candidate in puzzle.moves(in: state) {
                guard let next = puzzle.apply(candidate, to: state) else { continue }
                if !seen.contains(next) {
                    seen.insert(next)
                    queue.append(next)
                }
            }
        }
        return queue
    }

    /// The breadth-first distance of every reachable setting and the number of shortest edit sequences to it,
    /// counted independently of the validator (no saturation, solved settings expanded too).
    static func distancesAndCounts(_ puzzle: Puzzle) -> ([AuroraGeodeSetting: Int], [AuroraGeodeSetting: Int]) {
        var distance: [AuroraGeodeSetting: Int] = [puzzle.start: 0]
        var count: [AuroraGeodeSetting: Int] = [puzzle.start: 1]
        var queue: [AuroraGeodeSetting] = [puzzle.start]
        var head: Int = 0
        while head < queue.count {
            let state: AuroraGeodeSetting = queue[head]
            head += 1
            let here: Int = distance[state] ?? 0
            let ways: Int = count[state] ?? 0
            for move in puzzle.moves(in: state) {
                guard let next = puzzle.apply(move, to: state) else { continue }
                if let known = distance[next] {
                    if known == here + 1 { count[next] = (count[next] ?? 0) + ways }
                } else {
                    distance[next] = here + 1
                    count[next] = ways
                    queue.append(next)
                }
            }
        }
        return (distance, count)
    }

    /// The literal compass of the contract, written here: E, NE, N, NW, W, SW, S, SE.
    static let compassDX: [Int] = [1, 1, 0, -1, -1, -1, 0, 1]
    static let compassDY: [Int] = [0, 1, 1, 1, 0, -1, -1, -1]

    /// The moves of `state` written out by the contract: every free source in order, turns to aims 0 … 7 (the current
    /// aim skipped), then steps along 0 … 7 to an interior point (the independent interior) no other source holds.
    static func expectedMoves(_ level: Level, _ state: AuroraGeodeSetting) -> [AuroraGeodeEdit] {
        var result: [AuroraGeodeEdit] = []
        var occupied: Set<String> = []
        for source in state.sources { occupied.insert("\(source.x).\(source.y)") }
        for index in level.freeSources where index >= 0 && index < state.sources.count {
            let source: AuroraGeodeSource = state.sources[index]
            for aim in 0..<8 where aim != source.aim { result.append(Self.turn(index, aim)) }
            for direction in 0..<8 {
                let x: Int = source.x + Self.compassDX[direction]
                let y: Int = source.y + Self.compassDY[direction]
                guard Reference.isInterior(level, x: x, y: y), !occupied.contains("\(x).\(y)") else { continue }
                result.append(Self.step(index, direction))
            }
        }
        return result
    }

    @Test func rulesIDAndStart() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.fxSmall())
        #expect(puzzle.rulesID == "r03-g23-aurora-geode")
        #expect(puzzle.start.line == "3.3/2,3.1/5")
        #expect(puzzle.start == puzzle.level.startSetting)
        #expect(puzzle.start.sources.count == 2)
        #expect(puzzle.level.freeSources == [0, 1])
        #expect(!puzzle.isSolved(puzzle.start))
        let other: Puzzle = Puzzle(level: try Fixture.locked())
        #expect(other.rulesID == puzzle.rulesID)
        #expect(other.start.line == "5.1/5,4.3/5")
        #expect(other.level.locked == [0])
        #expect(other.level.freeSources == [1])
    }

    @Test func movesComeInFixedOrder() throws {
        let small: Puzzle = Puzzle(level: try Fixture.fxSmall())
        // The start `3.3/2,3.1/5`: s0 turns 0, 1, 3 … 7, steps 0, 4, 5, 6, 7; s1 turns 0 … 4, 6, 7, steps 1 … 4.
        let startMoves: [AuroraGeodeEdit] = [
            Self.turn(0, 0), Self.turn(0, 1), Self.turn(0, 3), Self.turn(0, 4), Self.turn(0, 5), Self.turn(0, 6),
            Self.turn(0, 7), Self.step(0, 0), Self.step(0, 4), Self.step(0, 5), Self.step(0, 6), Self.step(0, 7),
            Self.turn(1, 0), Self.turn(1, 1), Self.turn(1, 2), Self.turn(1, 3), Self.turn(1, 4), Self.turn(1, 6),
            Self.turn(1, 7), Self.step(1, 1), Self.step(1, 2), Self.step(1, 3), Self.step(1, 4),
        ]
        #expect(startMoves.count == 23)
        #expect(small.moves(in: small.start) == startMoves)
        #expect(Crystal.moves(small.level, small.start) == startMoves)
        let states: [AuroraGeodeSetting] = Self.reachable(small)
        #expect(states.count == 5_760)
        var mismatches: Int = 0
        var widest: Int = 0
        var narrowest: Int = Int.max
        for state in states {
            let moves: [AuroraGeodeEdit] = small.moves(in: state)
            if moves != Self.expectedMoves(small.level, state) {
                mismatches += 1
                Issue.record("moves differ at \(state.line)")
            }
            if moves != Crystal.moves(small.level, state) {
                mismatches += 1
                Issue.record("puzzle and crystal moves differ at \(state.line)")
            }
            // The settings the moves reach, in order, equal the independent successors.
            var reached: [AuroraGeodeSetting] = []
            for move in moves {
                if let next = small.apply(move, to: state) { reached.append(next) }
            }
            if reached != Reference.successors(small.level, state) {
                mismatches += 1
                Issue.record("successors differ at \(state.line)")
            }
            widest = max(widest, moves.count)
            narrowest = min(narrowest, moves.count)
        }
        #expect(mismatches == 0)
        #expect(widest == 26)
        #expect(narrowest == 19)
        // `r03-g23-locked`: only s1 (start 4.3/5): turns 0 … 4, 6, 7 and steps 0 … 7; s0 never.
        let locked: Puzzle = Puzzle(level: try Fixture.locked())
        let lockedMoves: [AuroraGeodeEdit] = [
            Self.turn(1, 0), Self.turn(1, 1), Self.turn(1, 2), Self.turn(1, 3), Self.turn(1, 4), Self.turn(1, 6),
            Self.turn(1, 7), Self.step(1, 0), Self.step(1, 1), Self.step(1, 2), Self.step(1, 3), Self.step(1, 4),
            Self.step(1, 5), Self.step(1, 6), Self.step(1, 7),
        ]
        #expect(locked.moves(in: locked.start) == lockedMoves)
        let lockedStates: [AuroraGeodeSetting] = Self.reachable(locked)
        #expect(lockedStates.count == 144)
        var lockedWidest: Int = 0
        var lockedNarrowest: Int = Int.max
        for state in lockedStates {
            let moves: [AuroraGeodeEdit] = locked.moves(in: state)
            #expect(moves == Self.expectedMoves(locked.level, state), "state \(state.line)")
            lockedWidest = max(lockedWidest, moves.count)
            lockedNarrowest = min(lockedNarrowest, moves.count)
            let first: String = state.sources.first?.text ?? ""
            #expect(first == "5.1/5", "state \(state.line)")
        }
        #expect(lockedWidest == 15)
        #expect(lockedNarrowest == 10)
    }

    @Test func applyRefusesExactlyWherePlayRefuses() throws {
        let small: Puzzle = Puzzle(level: try Fixture.fxSmall())
        let start: AuroraGeodeSetting = small.start
        // Explicit refusals at the start: sources outside 0 … 1, values outside 0 … 7, an unchanged aim, steps out of
        // the crystal ((3, 4) above s0, (4, 1) and (3, 0) beside s1).
        let refused: [AuroraGeodeEdit] = [
            Self.turn(2, 0), Self.turn(-1, 0), Self.step(100, 1), Self.turn(0, 8), Self.turn(0, -1), Self.step(1, 8),
            Self.step(1, -1), Self.turn(0, 2), Self.turn(1, 5), Self.step(0, 2), Self.step(1, 0), Self.step(1, 6),
            Self.turn(Int.max, 1), Self.step(Int.min, 0), Self.turn(1, Int.max), Self.step(0, Int.min),
        ]
        for move in refused {
            #expect(small.apply(move, to: start) == nil, "\(move)")
            #expect(Crystal.applied(small.level, start, move) == nil, "\(move)")
        }
        #expect(small.apply(Self.turn(0, 3), to: start)?.line == "3.3/3,3.1/5")
        #expect(small.apply(Self.step(1, 4), to: start)?.line == "3.3/2,2.1/5")
        // A step keeps the aim; turning back restores the setting.
        let turned: AuroraGeodeSetting? = small.apply(Self.turn(1, 0), to: start)
        #expect(turned?.line == "3.3/2,3.1/0")
        if let turned {
            #expect(small.apply(Self.turn(1, 5), to: turned) == start)
            #expect(small.apply(Self.turn(1, 0), to: turned) == nil)
        }
        // After s0's first step south, a second one lands on s1 at (3, 1): occupied.
        let lowered: AuroraGeodeSetting? = small.apply(Self.step(0, 6), to: start)
        #expect(lowered?.line == "3.2/2,3.1/5")
        if let lowered { #expect(small.apply(Self.step(0, 6), to: lowered) == nil) }

        // After several prefixes, every source −1 … n, every turn −1 … 8 and every step −1 … 8 is accepted by the
        // play exactly when `apply` gives a setting, and then with that setting and one more edit.
        let prefixes: [[AuroraGeodeEdit]] = [[], [Self.witness[0], Self.witness[1]], Self.witness]
        var accepted: Int = 0
        var refusedCount: Int = 0
        for prefix in prefixes {
            let counts: (Int, Int) = Self.compareWithPlay(small, prefix: prefix)
            accepted += counts.0
            refusedCount += counts.1
        }
        // Per prefix: 4 sources × (10 turns + 10 steps) = 80 probes; 23, 23 and 20 accepted.
        #expect(accepted == 66)
        #expect(refusedCount == 174)

        // `r03-g23-locked` (s0 locked): 80 probes, 15 accepted; counterexample 1: 3 × 20 probes, 14 accepted.
        let locked: Puzzle = Puzzle(level: try Fixture.locked())
        let lockedCounts: (Int, Int) = Self.compareWithPlay(locked, prefix: [])
        #expect(lockedCounts.0 == 15)
        #expect(lockedCounts.1 == 65)
        #expect(locked.apply(Self.turn(0, 0), to: locked.start) == nil)
        #expect(locked.apply(Self.step(0, 2), to: locked.start) == nil)
        let opposite: Puzzle = Puzzle(level: try Fixture.cxOpposite())
        let oppositeCounts: (Int, Int) = Self.compareWithPlay(opposite, prefix: [])
        #expect(oppositeCounts.0 == 14)
        #expect(oppositeCounts.1 == 46)

        // The budget belongs to the play: with all 6 edits spent the play refuses an edit the rules still allow.
        var spent: Play = Play(level: small.level)
        let toggles: [Int] = [4, 5, 4, 5, 4, 5]
        for tick in 0..<toggles.count { _ = spent.apply(Self.action(Self.turn(1, toggles[tick]), tick: tick)) }
        #expect(spent.edits == 6)
        #expect(spent.setting == start)
        let over: Result<Play.Outcome, ActionRejected> = spent.apply(Self.action(Self.turn(0, 3), tick: 6))
        #expect(over == .failure(ActionRejected(reason: .budgetExhausted)))
        #expect(small.apply(Self.turn(0, 3), to: spent.setting) != nil)
    }

    /// Plays `prefix` on `puzzle`'s level, then compares every source −1 … n, every turn −1 … 8 and every step −1 … 8
    /// with the play (budget left): the play accepts exactly when `apply` gives a setting, and then reaches it with
    /// one more edit; a refusal is an unknown source, a value out of range, a locked source, an unchanged aim, a step
    /// outside the crystal or onto another source. Returns (accepted, refused).
    static func compareWithPlay(_ puzzle: Puzzle, prefix: [AuroraGeodeEdit]) -> (Int, Int) {
        let level: Level = puzzle.level
        var base: Play = Play(level: level)
        var tick: Int = 0
        for move in prefix {
            let result: Result<Play.Outcome, ActionRejected> = base.apply(Self.action(move, tick: tick))
            #expect(result == .success(.open), "\(move)")
            tick += 1
        }
        #expect(base.edits == prefix.count)
        #expect(base.edits < level.budget)
        let state: AuroraGeodeSetting = base.setting
        #expect(Crystal.sourceID(level, source: level.sourceCount) == nil)
        #expect(Crystal.sourceID(level, source: -1) == nil)
        let refusals: Set<ActionRejected.Reason> = [
            .unknownSource, .valueOutOfRange, .lockedSource, .unchanged, .outsideCrystal, .occupied,
        ]
        let legal: [AuroraGeodeEdit] = puzzle.moves(in: state)
        var probes: [AuroraGeodeEdit] = []
        for source in -1...level.sourceCount {
            for value in -1...8 { probes.append(Self.turn(source, value)) }
            for value in -1...8 { probes.append(Self.step(source, value)) }
        }
        var accepted: Int = 0
        var refused: Int = 0
        for move in probes {
            let applied: AuroraGeodeSetting? = puzzle.apply(move, to: state)
            #expect((applied != nil) == legal.contains(move), "\(move)")
            #expect(Crystal.applied(level, state, move) == applied, "\(move)")
            var play: Play = base
            let result: Result<Play.Outcome, ActionRejected> = play.apply(Self.action(move, tick: tick))
            switch result {
            case .success:
                #expect(play.setting == applied, "\(move)")
                #expect(play.edits == prefix.count + 1, "\(move)")
                accepted += 1
            case .failure(let rejection):
                #expect(applied == nil, "\(move)")
                #expect(refusals.contains(rejection.reason), "\(move) \(rejection.reason)")
                #expect(play == base, "\(move)")
                refused += 1
            }
        }
        return (accepted, refused)
    }

    @Test func isSolvedEqualsPhysicalJudgementOnEverySetting() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.fxSmall())
        let states: [AuroraGeodeSetting] = Self.reachable(puzzle)
        #expect(states.count == 5_760)
        var solvedLines: [String] = []
        var mismatches: Int = 0
        for state in states {
            let physical: Bool = Self.isSolvedJudgement(Crystal.physicalJudge(puzzle.level, state))
            let plain: Bool = Reference.judgeText(puzzle.level, state) == "solved"
            if puzzle.isSolved(state) != physical || puzzle.isSolved(state) != plain {
                mismatches += 1
                Issue.record("isSolved differs at \(state.line)")
            }
            if puzzle.isSolved(state) { solvedLines.append(state.line) }
        }
        #expect(mismatches == 0)
        solvedLines.sort()
        #expect(solvedLines == [Self.mirrorSolution, Self.smallSolution])
        #expect(puzzle.isSolved(Fixture.setting(Self.smallSolution)))
        #expect(puzzle.isSolved(Fixture.setting(Self.mirrorSolution)))

        // The other levels with a judgement digest: reachable settings and solving settings (data-model, fixed
        // levels; `r03-g23-wide` has no digest and is left out).
        let levels: [Level] = [
            try Fixture.cxOpposite(), try Fixture.cxSpill(), try Fixture.cxCollide(), try Fixture.solo(),
            try Fixture.locked(), try Fixture.plain(), try Fixture.bevels(), try Fixture.tight(),
        ]
        let settings: [Int] = [80, 80, 5_760, 152, 144, 4_608, 184, 72]
        let solving: [Int] = [0, 0, 0, 1, 1, 2, 1, 1]
        for index in 0..<levels.count {
            let rules: Puzzle = Puzzle(level: levels[index])
            let all: [AuroraGeodeSetting] = Self.reachable(rules)
            #expect(all.count == settings[index], "\(rules.level.id)")
            var count: Int = 0
            for state in all {
                let plain: Bool = Reference.judgeText(rules.level, state) == "solved"
                #expect(rules.isSolved(state) == plain, "\(rules.level.id) \(state.line)")
                if rules.isSolved(state) { count += 1 }
            }
            #expect(count == solving[index], "\(rules.level.id)")
        }

        // The three counterexamples never solve, physically or by the certificate.
        let impossibles: [Puzzle] = [
            Puzzle(level: try Fixture.cxOpposite()), Puzzle(level: try Fixture.cxSpill()),
            Puzzle(level: try Fixture.cxCollide()),
        ]
        for rules in impossibles {
            #expect(rules.level.certifiedImpossible, "\(rules.level.id)")
            for state in Self.reachable(rules) {
                #expect(!rules.isSolved(state), "\(rules.level.id) \(state.line)")
                #expect(Crystal.judge(rules.level, state) == .impossible, "\(rules.level.id) \(state.line)")
            }
        }
    }

    @Test func ownSearchCountsTwentyFourShortestSequencesPerSolution() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.fxSmall())
        let result: ([AuroraGeodeSetting: Int], [AuroraGeodeSetting: Int]) = Self.distancesAndCounts(puzzle)
        #expect(result.0.count == 5_760)
        #expect(result.1.count == 5_760)
        let solution: AuroraGeodeSetting = Fixture.setting(Self.smallSolution)
        let mirror: AuroraGeodeSetting = Fixture.setting(Self.mirrorSolution)
        #expect(solution.line == Self.smallSolution)
        #expect(mirror.line == Self.mirrorSolution)
        #expect(result.0[solution] == 4)
        #expect(result.0[mirror] == 4)
        #expect(result.1[solution] == 24)
        #expect(result.1[mirror] == 24)
        #expect(Reference.shortestCount(puzzle.level, to: solution) == 24)
        #expect(Reference.shortestCount(puzzle.level, to: mirror) == 24)
        var farthest: Int = 0
        for value in result.0.values where value > farthest { farthest = value }
        #expect(farthest == 6)
        // Settings within 0 … 6 edits, cumulative and the start included (Analyze amendment A2).
        var within: [Int] = Array(repeating: 0, count: 7)
        for value in result.0.values {
            for limit in 0..<within.count where value <= limit { within[limit] += 1 }
        }
        let expectedWithin: [Int] = [1, 24, 223, 1_038, 2_764, 4_878, 5_760]
        #expect(within == expectedWithin)
        // The independent reachability agrees on every distance.
        let plain: [AuroraGeodeSetting: Int] = Reference.reachable(puzzle.level)
        #expect(plain == result.0)
        // Both witnesses replay to their solutions.
        let witnesses: [[AuroraGeodeEdit]] = [Self.witness, Self.mirrorWitness]
        let targets: [AuroraGeodeSetting] = [solution, mirror]
        for index in 0..<witnesses.count {
            var state: AuroraGeodeSetting = puzzle.start
            var legal: Bool = true
            for move in witnesses[index] {
                guard let next = puzzle.apply(move, to: state) else {
                    Issue.record("witness \(index) move \(move) refused at \(state.line)")
                    legal = false
                    break
                }
                state = next
            }
            #expect(legal)
            #expect(state == targets[index])
            #expect(puzzle.isSolved(state))
            #expect(Crystal.physicalJudge(puzzle.level, state) == .solved)
        }
    }

    @Test func certifyNoneAtFourAndGoalIsNotUnique() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.fxSmall())
        let four: FairnessBudget = try FairnessBudget(maxLength: 4)
        // `.none` with maxLength 4: valid, shortest 4, both mirror solutions found (counts saturate at 2).
        let open: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                 solution: Self.witness, uniqueness: .none,
                                                                 budget: four)
        let certificate: PuzzleCertificate = PuzzleValidator.certify(open, rules: puzzle)
        #expect(certificate.verdict == .valid)
        #expect(certificate.isValid)
        #expect(certificate.shortest == 4)
        #expect(certificate.solvedStates == 2)
        #expect(certificate.shortestPaths == 2)
        #expect(certificate.maxBranching == 26)
        // The mirror witness certifies the same way.
        let mirrored: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                     solution: Self.mirrorWitness, uniqueness: .none,
                                                                     budget: four)
        #expect(PuzzleValidator.certify(mirrored, rules: puzzle).verdict == .valid)
        // The model gives 2,764 settings within 4 edits (file header); read from the first host run and compared.
        let explored: Int = certificate.explored
        let agrees: String = explored == Self.modelExplored ? "agrees" : "DIFFERS, trace it"
        print("AuroraGeodePuzzleTests explored at maxLength 4: \(explored) (model 2764, \(agrees))")
        checkPin("explored-4", String(explored), Self.pinnedExploredFour)
        #expect(explored <= Self.modelExplored)
        // `.goal` never holds: two solved states (the mirror solution).
        let goal: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                 solution: Self.witness, uniqueness: .goal,
                                                                 budget: four)
        let goalCertificate: PuzzleCertificate = PuzzleValidator.certify(goal, rules: puzzle)
        #expect(goalCertificate.verdict == .notUnique)
        #expect(goalCertificate.shortest == 4)
        #expect(goalCertificate.solvedStates == 2)
        // `.solution` never holds either: 48 shortest sequences in all (saturated at 2).
        let unique: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                   solution: Self.witness, uniqueness: .solution,
                                                                   budget: four)
        let notUnique: PuzzleCertificate = PuzzleValidator.certify(unique, rules: puzzle)
        #expect(notUnique.verdict == .notUnique)
        #expect(notUnique.shortest == 4)
    }

    @Test func certifyNamesAnIllegalMoveAndRefusesANonSolvingWitness() throws {
        let puzzle: Puzzle = Puzzle(level: try Fixture.fxSmall())
        let budget: FairnessBudget = try FairnessBudget(maxLength: 6)
        // Sources outside the crystal's sources, values outside 0 … 7, an unchanged aim and a step out of the crystal
        // are not moves of the start.
        let illegal: [AuroraGeodeEdit] = [
            Self.turn(2, 0), Self.turn(-1, 0), Self.turn(0, 2), Self.turn(0, 8), Self.step(0, 2), Self.step(1, 0),
        ]
        for move in illegal {
            var solution: [AuroraGeodeEdit] = [move]
            for edit in Self.witness { solution.append(edit) }
            let level: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                      solution: solution, budget: budget)
            #expect(PuzzleValidator.certify(level, rules: puzzle).verdict == .illegalMove(0), "\(move)")
        }
        // The witness out of order: s0's second step south lands on s1 (occupied), the move at index 1.
        let collided: [AuroraGeodeEdit] = [Self.step(0, 6), Self.step(0, 6), Self.step(1, 4), Self.turn(0, 3)]
        let collidedLevel: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID,
                                                                          start: puzzle.start, solution: collided,
                                                                          budget: budget)
        #expect(PuzzleValidator.certify(collidedLevel, rules: puzzle).verdict == .illegalMove(1))
        // A locked source is not a move of `r03-g23-locked`.
        let locked: Puzzle = Puzzle(level: try Fixture.locked())
        let lockedLevel: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: locked.rulesID, start: locked.start,
                                                                        solution: [Self.turn(0, 0)], budget: budget)
        #expect(PuzzleValidator.certify(lockedLevel, rules: locked).verdict == .illegalMove(0))
        // Three of the four witness edits do not solve; neither does the empty witness.
        let partial: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                    solution: Array(Self.witness.prefix(3)),
                                                                    uniqueness: .none, budget: budget)
        #expect(PuzzleValidator.certify(partial, rules: puzzle).verdict == .notSolved)
        let empty: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: puzzle.rulesID, start: puzzle.start,
                                                                  solution: [], budget: budget)
        #expect(PuzzleValidator.certify(empty, rules: puzzle).verdict == .notSolved)
        // Counterexample 1 certifies no witness: E and W are never both lit.
        let opposite: Puzzle = Puzzle(level: try Fixture.cxOpposite())
        let oppositeMoves: [AuroraGeodeEdit] = [
            Self.turn(0, 1), Self.turn(0, 2), Self.turn(0, 3), Self.turn(0, 4), Self.turn(0, 5), Self.turn(0, 6),
            Self.turn(0, 7), Self.step(0, 0), Self.step(0, 1), Self.step(0, 2), Self.step(0, 3), Self.step(0, 4),
            Self.step(0, 6), Self.step(0, 7),
        ]
        #expect(opposite.moves(in: opposite.start) == oppositeMoves)
        let refuted: PuzzleLevel<Puzzle> = try PuzzleLevel<Puzzle>(rulesID: opposite.rulesID, start: opposite.start,
                                                                    solution: [Self.turn(0, 4)], budget: budget)
        #expect(PuzzleValidator.certify(refuted, rules: opposite).verdict == .notSolved)
    }
}
