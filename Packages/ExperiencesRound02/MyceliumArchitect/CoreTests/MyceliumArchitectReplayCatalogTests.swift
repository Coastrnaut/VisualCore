// MyceliumArchitectReplayCatalogTests — feature 517 (R02-G22-07) T-R02G2207-005 (FR-R02G2207-004, 006;
// SC-R02G2207-004; clarifications Q1, Q4), modelled on feature 507's BinaryGardensReplayCatalogTests. Every stored
// trace of the 100 certified levels replays through the adapter: each level is opened by preparing its seed (the
// opening opens every level up to it) and won in campaign with its certified nutrient, blocker, clear, seed and unseed
// actions and the run (a verified result whose trace is those actions and the run, equal to the witness's actions),
// then `replay.start [level]` opens a fresh play with the tutorial done and the pulses run shown (its fingerprint the
// witness file's fingerprint before the first action); before every step pulse 0 is shown with `growth.show` (allowed
// during replay, presentation only), and `replay.step` runs to the end, each step's play fingerprint equal to the
// witness file's recorded fingerprint after that action (`docs/games/mycelium-architect/levels/NNN.witness.json`,
// located from this file as MyceliumArchitectPanelWinTests locates it and read with the plain decoder: the fingerprints
// after begin, after the dismissed tutorial on a tutorial level, then one per action) and the pulses run shown again
// after it; a play action during the replay is refused `r02-g22.replay` and changes nothing; the replay ends won, one
// more step is refused `r02-g22.replay-end`, the progress never changes, and `replay.stop` returns to campaign at that
// level with the progress unchanged. A fresh play holds its begin (and dismissTutorial) records, so the replay's start
// is checked as a fresh play, not as empty records. The witness files must be present: a missing directory fails,
// never passes silently. Ten groups of ten levels, each well under the 10 s rule (certifying a level is cached per
// process). Explicit types, plain loops, no wall-clock asserts.
import Foundation
import Testing
@testable import MyceliumArchitectCore
import VisualCoreExperience

@Suite struct MyceliumArchitectReplayCatalogTests {
    typealias Core = MyceliumArchitectExperienceCore
    typealias Action = MyceliumArchitectAction
    typealias Rule = MyceliumArchitectExperienceRule

    /// The repository's witness directory, found from this file (five levels up: CoreTests, MyceliumArchitect, the
    /// package, Packages).
    private static let witnessDirectory: URL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("docs/games/mycelium-architect/levels", isDirectory: true)

    /// The first level of each group of ten, 1, 11, … 91.
    static let groups: [Int] = [1, 11, 21, 31, 41, 51, 61, 71, 81, 91]

    /// The `r02-g22.replay-end` refusal.
    private static let replayEnd: ActionResult = .rejected(.rule(code: Rule.replayEnd))

    /// The `r02-g22.replay` refusal.
    private static let replayRefusal: ActionResult = .rejected(.rule(code: Rule.replay))

    /// An action of `control` with `values`.
    private static func act(_ control: String, _ values: [Double] = []) -> ExperienceAction {
        ExperienceAction(control: control, values: values, step: 0)
    }

    /// The adapter action of a kernel action.
    private static func act(_ action: Action) -> ExperienceAction {
        switch action {
        case .nutrient(let cell): return act("cell.nutrient", [Double(cell.column), Double(cell.row)])
        case .blocker(let cell): return act("cell.blocker", [Double(cell.column), Double(cell.row)])
        case .clear(let cell): return act("cell.clear", [Double(cell.column), Double(cell.row)])
        case .seed(let direction): return act("root.seed", [Double(direction.rawValue)])
        case .unseed(let direction): return act("root.unseed", [Double(direction.rawValue)])
        case .run: return act("growth.run")
        }
    }

    /// The file name of level `number`'s witness, `NNN.witness.json`.
    private static func witnessName(_ number: Int) -> String {
        String(format: "%03d.witness.json", number)
    }

    /// The stored witness of level `number`, read with the plain decoder.
    private static func witness(_ number: Int) throws -> MyceliumArchitectWitness {
        let data: Data = try Data(contentsOf: witnessDirectory.appendingPathComponent(witnessName(number)))
        return try JSONDecoder().decode(MyceliumArchitectWitness.self, from: data)
    }

    /// The certified nutrient, blocker, clear, seed and unseed actions of level `number`, then the run.
    private static func certifiedTrace(_ number: Int) throws -> [Action] {
        var actions: [Action] = Core.arrangementPlan(of: try Core.generated(number: number))
        actions.append(.run)
        return actions
    }

    /// The core prepared on level `number` (open, campaign) with the level won from its certified trace.
    private static func won(_ number: Int) async throws -> Core {
        var core: Core = try await Core.prepare(seed: UInt64(number - 1))
        #expect(core.levelNumber == number && core.mode == .campaign, "level \(number)")
        #expect(core.progress.isOpen(number), "level \(number)")
        for action in try certifiedTrace(number) {
            #expect(core.apply(act(action)) == .accepted, "level \(number) \(action)")
        }
        #expect(core.play.stage == .won, "level \(number)")
        return core
    }

    /// Wins level `number` in campaign, replays its stored trace step by step against the recorded fingerprints and
    /// checks the replay ends won with the pulses run shown and the progress unchanged.
    private static func check(_ number: Int) async throws {
        var core: Core = try await won(number)
        let actions: [Action] = try certifiedTrace(number)
        let result: MyceliumArchitectProgress.Result = try #require(core.progress.solved[number])
        #expect(result.verified && result.trace == actions, "level \(number)")
        #expect(core.canReplay(level: number), "level \(number)")
        let stored: MyceliumArchitectWitness = try witness(number)
        #expect(stored.number == number && stored.actions == result.trace, "level \(number)")
        try #require(stored.fingerprints.count > result.trace.count)
        let recorded: [String] = Array(stored.fingerprints.suffix(result.trace.count))
        let opening: String = stored.fingerprints[stored.fingerprints.count - result.trace.count - 1]
        let progress: MyceliumArchitectProgress = core.progress
        #expect(core.apply(act("replay.start", [Double(number)])) == .accepted, "level \(number)")
        #expect(core.mode == .replay(level: number) && core.tutorial == .done, "level \(number)")
        #expect(core.isReplaying && core.replayPosition == 0, "level \(number)")
        #expect(core.shownPulse == core.play.report.pulsesRun, "level \(number)")
        #expect(core.replayLength == result.trace.count, "level \(number)")
        let fresh: MyceliumArchitectPlay = try Core.freshPlay(of: try Core.level(number: number))
        #expect(core.play == fresh && core.play.fingerprint == opening, "level \(number)")
        #expect(core.progress == progress, "level \(number)")
        // A play action during the replay is refused and changes nothing.
        let before: Core = core
        #expect(core.apply(act(actions[0])) == replayRefusal, "level \(number)")
        #expect(core.apply(act("growth.run")) == replayRefusal, "level \(number)")
        #expect(core == before && core.replayPosition == 0, "level \(number)")
        var index: Int = 0
        while index < result.trace.count {
            // Pulse 0 shown (presentation, allowed during replay); the step shows the pulses run again.
            #expect(core.apply(act("growth.show", [0])) == .accepted, "level \(number) step \(index)")
            #expect(core.shownPulse == 0, "level \(number) step \(index)")
            #expect(core.apply(act("replay.step")) == .accepted, "level \(number) step \(index)")
            #expect(core.play.fingerprint == recorded[index], "level \(number) step \(index)")
            #expect(core.shownPulse == core.play.report.pulsesRun, "level \(number) step \(index)")
            #expect(core.replayPosition == index + 1, "level \(number) step \(index)")
            #expect(core.progress == progress, "level \(number) step \(index)")
            index += 1
        }
        #expect(core.play.stage == .won && core.outcome?.code == Core.wonCode, "level \(number)")
        #expect(core.apply(act("replay.step")) == replayEnd, "level \(number)")
        #expect(core.mode == .replay(level: number) && core.progress == progress, "level \(number)")
        #expect(core.shownPulse == core.play.report.pulsesRun, "level \(number)")
        #expect(core.apply(act("replay.stop")) == .accepted, "level \(number)")
        #expect(core.mode == .campaign && core.levelNumber == number && core.progress == progress, "level \(number)")
    }

    @Test("the 100 stored witness files are present (an isolated copy without them fails, never skips)")
    func witnessFilesArePresent() {
        var number: Int = 1
        var missing: [String] = []
        while number <= 100 {
            let path: String = Self.witnessDirectory.appendingPathComponent(Self.witnessName(number)).path
            if !FileManager.default.fileExists(atPath: path) { missing.append(Self.witnessName(number)) }
            number += 1
        }
        #expect(missing.isEmpty, "missing in \(Self.witnessDirectory.path): \(missing)")
    }

    @Test(arguments: groups)
    func storedTracesOfTenLevelsReplayToTheirRecordedFingerprints(first: Int) async throws {
        var number: Int = first
        while number <= first + 9 {
            try await Self.check(number)
            number += 1
        }
    }
}
