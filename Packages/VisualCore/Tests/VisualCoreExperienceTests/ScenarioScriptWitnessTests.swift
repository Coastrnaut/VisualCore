// ScenarioScriptWitnessTests — feature R03-G06-10 T-R03G0610-005 (agent D) (research R2 S1 … S3; FR-R03G0610-012;
// contract specs/r03-g06-10-implementation-lock-and-device-read/contracts/api.md): the shared witness win, the
// alternating sweep, the spend-and-fail and the trial-pattern fail of a scenario script produce exactly the entries,
// steps, cores and digests the five round-three games' own loops produce. Each lift is played next to a copy of the
// games' loop (written below on a test-only tally game, seed 0) and the two scripts must agree in every entry; the
// failure paths (a witness that does not solve, a fail that solves, no pattern that fails, an empty sweep) break the
// script as the games' loops do. Seed 0, no clock.
#if DEBUG || VISUALCORE_AUTOMATION
import Foundation
import Testing
import VisualCoreDiagnostics
import VisualCoreExperience
import VisualCorePersistence

/// A one-dial puzzle: `tally.turn [0, delta]` moves the value by a whole delta of −3 … 3 (0 is refused) while the
/// budget of 4 moves allows; `play.commit` solves when the value is on the target, fails when the budget is spent and
/// is refused otherwise. A finished play refuses everything. Seed 0 prepares value 0, target 2.
private struct TallyCore: ExperienceCore, Codable, Equatable {
    var value = 0
    var target = 2
    var spent = 0
    var budget = 4
    var finished: String?

    static var migrations: MigrationChain { MigrationChain(currentVersion: 1) }
    static var controls: [ExperienceControl] {
        [ExperienceControl(id: "tally.turn", ranges: [0...1, -3...3]), ExperienceControl(id: "play.commit")]
    }
    static func prepare(seed: UInt64) async throws -> TallyCore { TallyCore() }
    mutating func update(step: Int) {}
    mutating func apply(_ action: ExperienceAction) -> ActionResult {
        guard finished == nil else { return .rejected(.rule(code: "over")) }
        if action.control == "play.commit" {
            if value == target {
                finished = PuzzleCoreParts.solvedCode
                return .accepted
            }
            guard spent >= budget else { return .rejected(.rule(code: "open")) }
            finished = PuzzleCoreParts.failedCode
            return .accepted
        }
        let delta = Int(action.values[1])
        guard delta != 0, spent < budget else { return .rejected(.rule(code: "spent")) }
        value += delta
        spent += 1
        return .accepted
    }
    mutating func reset() { self = TallyCore() }
    func writeDigest(into builder: inout DigestBuilder) throws(DigestError) {
        builder.add(value)
        builder.add(target)
        builder.add(spent)
        builder.add(budget)
        builder.add(finished ?? "")
    }
    var outcome: ExperienceOutcome? {
        guard let code = finished else { return nil }
        return ExperienceOutcome(code: code)
    }
}

/// The games' own loops, copied with the game's names replaced by parameters, for comparison with the lifts.
extension ScenarioScript where Core == TallyCore {
    /// Harmonic Helix's `win` (RC, PS, HA and CAS send the same entries from their command lists).
    fileprivate mutating func gamesWin(_ moves: [(control: String, values: [Double])], firstSteps: Int, gap: Int) {
        for (index, command) in moves.enumerated() {
            send(command.control, command.values, steps: index == 0 ? firstSteps : gap, expect: .accepted)
        }
        send("play.commit", steps: moves.isEmpty ? firstSteps : 1, expect: .accepted)
        require(core.outcome?.code == PuzzleCoreParts.solvedCode)
    }

    /// Harmonic Helix's and Ripple Clockwork's `fail`.
    fileprivate mutating func gamesFailByPatterns(budget: Int) {
        let patterns: [[Int]] = [[1, -1], [-1, 1], [1], [-1]]
        for pattern in patterns {
            var trial: ScenarioScript<TallyCore> = self
            for index in 0..<budget {
                trial.send("tally.turn", [0, Double(pattern[index % pattern.count])], expect: .accepted)
            }
            trial.send("play.commit", expect: .accepted)
            if !trial.broken && trial.core.outcome?.code == PuzzleCoreParts.failedCode {
                self = trial
                return
            }
        }
        require(false)
    }

    /// Color Alchemy Spires' `fail` loop (Prism Symphony and Harmonic Archipelago send `[a, 1]`, `[a, −1]`).
    fileprivate mutating func gamesSpendAndFail(_ forward: (control: String, values: [Double]),
                                                _ back: (control: String, values: [Double]), remaining: Int) {
        for index in 0..<max(remaining, 0) {
            let command: (control: String, values: [Double]) = index % 2 == 0 ? forward : back
            send(command.control, command.values, expect: .accepted)
        }
        send("play.commit", expect: .accepted)
        require(core.outcome?.code == PuzzleCoreParts.failedCode)
    }

    /// Color Alchemy Spires' `sweep` loop (Prism Symphony and Harmonic Archipelago send one command throughout).
    fileprivate mutating func gamesSweep(_ forward: (control: String, values: [Double]),
                                         _ back: (control: String, values: [Double]), remaining: Int,
                                         firstSteps: Int) {
        require(remaining > 0)
        for index in 0..<max(remaining, 0) {
            let command: (control: String, values: [Double]) = index % 2 == 0 ? forward : back
            send(command.control, command.values, steps: index == 0 ? firstSteps : 1, expect: .accepted)
        }
    }
}

@Suite struct ScenarioScriptWitnessTests {
    private typealias Script = ScenarioScript<TallyCore>
    private typealias Command = (control: String, values: [Double])

    private static let up: Command = (control: "tally.turn", values: [0, 1])
    private static let down: Command = (control: "tally.turn", values: [0, -1])

    /// A recording script on `core` (default: the seed-0 opening, value 0, target 2).
    private static func script(_ core: TallyCore = TallyCore()) throws -> Script {
        var script = Script(id: try #require(ExperienceID(rawValue: "r03-g99.witness-test")), core: core)
        script.recordsDigests = true
        return script
    }

    /// Whether two scripts played the same entries to the same step, core, digest and broken flag.
    private static func same(_ lhs: Script, _ rhs: Script) -> Bool {
        lhs.entries == rhs.entries && lhs.step == rhs.step && lhs.core == rhs.core && lhs.broken == rhs.broken
            && lhs.digest() == rhs.digest()
    }

    @Test func theWitnessWinEqualsTheGamesLoop() throws {
        let gaps: [(first: Int, gap: Int)] = [(1, 1), (3, 10), (30, 2)]
        for spacing in gaps {
            var lifted = try Self.script()
            lifted.playWitness([Self.up, Self.up], firstSteps: spacing.first, gap: spacing.gap,
                               solvedCode: PuzzleCoreParts.solvedCode)
            var games = try Self.script()
            games.gamesWin([Self.up, Self.up], firstSteps: spacing.first, gap: spacing.gap)
            #expect(Self.same(lifted, games))
            #expect(!lifted.broken)
            #expect(lifted.entries.count == 3)
            #expect(lifted.entries.map(\.steps) == [spacing.first, spacing.gap, 1])
            #expect(lifted.core.outcome?.code == PuzzleCoreParts.solvedCode)
        }
    }

    @Test func anEmptyWitnessCommitsAfterTheFirstSteps() throws {
        var lifted = try Self.script(TallyCore(target: 0))
        lifted.playWitness([], firstSteps: 7, gap: 3, solvedCode: PuzzleCoreParts.solvedCode)
        var games = try Self.script(TallyCore(target: 0))
        games.gamesWin([], firstSteps: 7, gap: 3)
        #expect(Self.same(lifted, games))
        #expect(lifted.entries.map(\.steps) == [7])
        #expect(lifted.entries.first?.action == ScriptedAction("play.commit", []))
        #expect(!lifted.broken)
    }

    @Test func aWitnessThatDoesNotSolveBreaksTheScript() throws {
        var lifted = try Self.script()
        lifted.playWitness([Self.up], firstSteps: 1, gap: 1, solvedCode: PuzzleCoreParts.solvedCode)
        var games = try Self.script()
        games.gamesWin([Self.up], firstSteps: 1, gap: 1)
        #expect(Self.same(lifted, games))
        #expect(lifted.broken)
    }

    @Test func spendAndFailEqualsTheGamesLoop() throws {
        var lifted = try Self.script()
        lifted.spendAndFail(Self.up, Self.down, count: 4, failedCode: PuzzleCoreParts.failedCode)
        var games = try Self.script()
        games.gamesSpendAndFail(Self.up, Self.down, remaining: 4)
        #expect(Self.same(lifted, games))
        #expect(!lifted.broken)
        #expect(lifted.entries.count == 5)
        #expect(lifted.entries.map(\.steps) == [1, 1, 1, 1, 1])
        #expect(lifted.core.outcome?.code == PuzzleCoreParts.failedCode)
    }

    @Test func spendAndFailThatSolvesBreaksTheScript() throws {
        var lifted = try Self.script(TallyCore(target: 0))
        lifted.spendAndFail(Self.up, Self.down, count: 4, failedCode: PuzzleCoreParts.failedCode)
        var games = try Self.script(TallyCore(target: 0))
        games.gamesSpendAndFail(Self.up, Self.down, remaining: 4)
        #expect(Self.same(lifted, games))
        #expect(lifted.broken)
    }

    @Test func spendAndFailWithNothingLeftOnlyCommits() throws {
        var lifted = try Self.script(TallyCore(spent: 4))
        lifted.spendAndFail(Self.up, Self.down, count: -2, failedCode: PuzzleCoreParts.failedCode)
        var games = try Self.script(TallyCore(spent: 4))
        games.gamesSpendAndFail(Self.up, Self.down, remaining: -2)
        #expect(Self.same(lifted, games))
        #expect(lifted.entries.count == 1)
        #expect(!lifted.broken)
    }

    @Test func theAlternatingSweepEqualsTheGamesLoop() throws {
        var alternating = try Self.script()
        alternating.sendAlternating(Self.up, Self.down, count: 4, firstSteps: 5)
        var games = try Self.script()
        games.gamesSweep(Self.up, Self.down, remaining: 4, firstSteps: 5)
        #expect(Self.same(alternating, games))
        #expect(alternating.entries.map(\.steps) == [5, 1, 1, 1])
        #expect(alternating.core.value == 0)
        #expect(!alternating.broken)

        var single = try Self.script()
        single.sendAlternating(Self.up, Self.up, count: 3, firstSteps: 2)
        var gamesSingle = try Self.script()
        gamesSingle.gamesSweep(Self.up, Self.up, remaining: 3, firstSteps: 2)
        #expect(Self.same(single, gamesSingle))
        #expect(single.core.value == 3)
        #expect(single.core.outcome == nil)
    }

    @Test func anEmptySweepBreaksTheScriptAndSendsNothing() throws {
        var lifted = try Self.script()
        lifted.sendAlternating(Self.up, Self.down, count: 0, firstSteps: 1)
        var games = try Self.script()
        games.gamesSweep(Self.up, Self.down, remaining: 0, firstSteps: 1)
        #expect(Self.same(lifted, games))
        #expect(lifted.entries.isEmpty)
        #expect(lifted.broken)
    }

    @Test func theTrialPatternFailEqualsTheGamesLoop() throws {
        let patterns: [[Double]] = [[1, -1], [-1, 1], [1], [-1]]
        // Target 2: the first pattern ends on 0 and fails.
        var first = try Self.script()
        first.failByPatterns(control: "tally.turn", prefix: [0], patterns: patterns, budget: 4,
                             failedCode: PuzzleCoreParts.failedCode)
        var gamesFirst = try Self.script()
        gamesFirst.gamesFailByPatterns(budget: 4)
        #expect(Self.same(first, gamesFirst))
        #expect(!first.broken)
        #expect(first.entries.compactMap(\.action) == [ScriptedAction("tally.turn", [0, 1]),
                                                       ScriptedAction("tally.turn", [0, -1]),
                                                       ScriptedAction("tally.turn", [0, 1]),
                                                       ScriptedAction("tally.turn", [0, -1]),
                                                       ScriptedAction("play.commit", [])])
        // Target 0: both alternations end on 0 and solve; the third pattern (all +1) is played.
        var third = try Self.script(TallyCore(target: 0))
        third.failByPatterns(control: "tally.turn", prefix: [0], patterns: patterns, budget: 4,
                             failedCode: PuzzleCoreParts.failedCode)
        var gamesThird = try Self.script(TallyCore(target: 0))
        gamesThird.gamesFailByPatterns(budget: 4)
        #expect(Self.same(third, gamesThird))
        #expect(!third.broken)
        #expect(third.core.value == 4)
        #expect(third.core.outcome?.code == PuzzleCoreParts.failedCode)
    }

    @Test func noFailingPatternBreaksTheScriptAndKeepsItsEntries() throws {
        // Target 0 with only the two alternations: both solve, so nothing is played and the script breaks.
        var lifted = try Self.script(TallyCore(target: 0))
        lifted.failByPatterns(control: "tally.turn", prefix: [0], patterns: [[1, -1], [-1, 1], []], budget: 4,
                              failedCode: PuzzleCoreParts.failedCode)
        #expect(lifted.entries.isEmpty)
        #expect(lifted.step == 0)
        #expect(lifted.core == TallyCore(target: 0))
        #expect(lifted.broken)
    }

    @Test func theLiftsAreDeterministic() throws {
        var specs: [ScenarioSpec] = []
        for _ in 0..<2 {
            var script = try Self.script()
            let initial = try #require(script.digest())
            script.playWitness([Self.up, Self.up], firstSteps: 2, gap: 3, solvedCode: PuzzleCoreParts.solvedCode)
            specs.append(try #require(script.spec("witness", seed: 0, initial: initial)))
        }
        #expect(specs[0] == specs[1])
    }
}
#endif
