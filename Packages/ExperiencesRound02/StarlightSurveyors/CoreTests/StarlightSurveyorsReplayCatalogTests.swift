// StarlightSurveyorsReplayCatalogTests — feature 547 (R02-G25-07) T-R02G2507-005, agent C (FR-R02G2507-004, 006;
// SC-R02G2507-004; clarifications Q2, Q4, Q5), modelled on feature 537's CrystalQuarryReplayCatalogTests. Every
// stored trace of the 100 certified levels replays through the adapter: each level is opened by preparing its seed
// (the opening opens every level up to it, none won) and won in campaign with its certified actions
// (`StarlightSurveyorsSolver.actions(_:)`: the turns, zooms and locks, the commit last), giving a verified result
// whose trace is those actions, equal to the witness's actions (5 … 12 of them), with three stars for the certified
// length; outside a replay `replay.step` and `replay.stop` and a `replay.start` of a level without a verified result
// are refused `r02-g25.no-replay` (a fractional level `r02-g25.not-whole`); then `replay.start [level]` opens a fresh
// play with the tutorial done (its fingerprint the witness file's fingerprint before the first action), a play action
// during the replay is refused `r02-g25.replay` and changes nothing, while `tutorial.dismiss` and `settings.sound` stay
// allowed; `replay.step` runs to the end, each step's play fingerprint equal to the witness file's recorded fingerprint
// after that action — step i (counting from 1) equals fingerprint i + 1, or i + 2 on the tutorial levels 1 … 3, whose
// file also records the fingerprint after the dismissed tutorial (`docs/games/starlight-surveyors/levels/
// NNN.witness.json`, located from this file as StarlightSurveyorsCatalogTests locates it and read with the plain
// decoder); `replayPosition` counts the steps and `replayLength` is the trace's count; the replay ends won, one more
// step is refused `r02-g25.replay-end`, the progress (stars included) never changes, and `replay.stop` returns to
// campaign at that level with the progress unchanged, after which `replay.step` is refused `r02-g25.no-replay` again.
// The witness files must be present: a missing directory fails, never passes silently. Ten groups of ten levels, each
// well under the 10 s rule (certifying a level is cached per process). Explicit types, plain loops, no clock, no
// wall-clock asserts.
import Foundation
import Testing
@testable import StarlightSurveyorsCore
import VisualCoreExperience

/// The number, actions and recorded fingerprints of a stored witness (the other fields are ignored by the plain
/// decoder).
private struct ReplayCatalogWitness: Decodable {
    /// The manifest number of the level.
    let number: Int
    /// The witness actions: the plan's turns, zooms and locks, then `commit`.
    let actions: [StarlightSurveyorsAction]
    /// The play fingerprints after `begin`, after `dismissTutorial` when the level has a tutorial, and after each
    /// action.
    let fingerprints: [String]
}

@Suite struct StarlightSurveyorsReplayCatalogTests {
    /// The adapter under test.
    typealias Core = StarlightSurveyorsExperienceCore
    /// The kernel action.
    typealias Action = StarlightSurveyorsAction
    /// The adapter's rule codes.
    typealias Rule = StarlightSurveyorsExperienceRule

    /// The repository's witness directory, found from this file (five levels up: CoreTests, StarlightSurveyors, the
    /// package, Packages).
    private static let witnessDirectory: URL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("docs/games/starlight-surveyors/levels", isDirectory: true)

    /// The first level of each group of ten, 1, 11, … 91.
    static let groups: [Int] = [1, 11, 21, 31, 41, 51, 61, 71, 81, 91]

    /// The `r02-g25.no-replay` refusal.
    private static let noReplay: ActionResult = .rejected(.rule(code: Rule.noReplay))

    /// The `r02-g25.replay-end` refusal.
    private static let replayEnd: ActionResult = .rejected(.rule(code: Rule.replayEnd))

    /// The `r02-g25.replay` refusal.
    private static let replayRefusal: ActionResult = .rejected(.rule(code: Rule.replay))

    /// The `r02-g25.not-whole` refusal.
    private static let notWhole: ActionResult = .rejected(.rule(code: Rule.notWhole))

    /// An action of `control` with `values`.
    private static func act(_ control: String, _ values: [Double] = []) -> ExperienceAction {
        ExperienceAction(control: control, values: values, step: 0)
    }

    /// The adapter action of a kernel action.
    private static func act(_ action: Action) -> ExperienceAction {
        switch action {
        case .turn(let axis, let step): return act("gimbal.turn", [Double(axis.rawValue), Double(step.rawValue)])
        case .zoom(let step): return act("zoom.step", [Double(step.rawValue)])
        case .lock: return act("checkpoint.lock")
        case .unlock: return act("checkpoint.unlock")
        case .commit: return act("alignment.commit")
        }
    }

    /// The file name of level `number`'s witness, `NNN.witness.json`.
    private static func witnessName(_ number: Int) -> String {
        String(format: "%03d", number) + ".witness.json"
    }

    /// The stored witness of level `number`, read with the plain decoder.
    private static func witness(_ number: Int) throws -> ReplayCatalogWitness {
        let data: Data = try Data(contentsOf: witnessDirectory.appendingPathComponent(witnessName(number)))
        return try JSONDecoder().decode(ReplayCatalogWitness.self, from: data)
    }

    /// The certified turns, zooms and locks of level `number`, then the commit.
    private static func certifiedTrace(_ number: Int) throws -> [Action] {
        StarlightSurveyorsSolver.actions(try Core.generated(number: number).solution.moves)
    }

    /// The core prepared on level `number` (open, campaign) with the level won from its certified trace.
    private static func won(_ number: Int) async throws -> Core {
        var core: Core = try await Core.prepare(seed: UInt64(number - 1))
        #expect(core.levelNumber == number && core.mode == .campaign, "level \(number)")
        #expect(core.progress.isOpen(number) && !core.canReplay(level: number), "level \(number)")
        for action in try certifiedTrace(number) {
            #expect(core.apply(act(action)) == .accepted, "level \(number) \(action)")
        }
        #expect(core.play.stage == .won, "level \(number)")
        return core
    }

    /// The replay refusals outside a replay: `replay.step`, `replay.stop` and `replay.start` of a level without a
    /// verified result are refused `r02-g25.no-replay`, a fractional level `r02-g25.not-whole`, and nothing changes.
    private static func checkRefusedOutsideReplay(_ core: inout Core, number: Int) {
        let before: Core = core
        let unsolved: Int = number == 1 ? 2 : 1
        #expect(!core.canReplay(level: unsolved), "level \(number)")
        #expect(core.apply(act("replay.step")) == noReplay, "level \(number)")
        #expect(core.apply(act("replay.stop")) == noReplay, "level \(number)")
        #expect(core.apply(act("replay.start", [Double(unsolved)])) == noReplay, "level \(number)")
        #expect(core.apply(act("replay.start", [1.5])) == notWhole, "level \(number)")
        #expect(core == before && core.mode == .campaign, "level \(number)")
        #expect(core.replayPosition == 0 && core.replayLength == 0, "level \(number)")
    }

    /// Wins level `number` in campaign, replays its stored trace step by step against the recorded fingerprints and
    /// checks the replay ends won with the progress unchanged.
    private static func check(_ number: Int) async throws {
        var core: Core = try await won(number)
        let actions: [Action] = try certifiedTrace(number)
        let generated: StarlightSurveyorsGeneratedLevel = try Core.generated(number: number)
        #expect(actions == generated.solution.actions, "level \(number)")
        let result: StarlightSurveyorsProgress.Result = try #require(core.progress.solved[number])
        let certifiedLength: Int = StarlightSurveyorsProgress.certifiedLength(generated.solution.moves)
        #expect(result.verified && result.trace == actions, "level \(number)")
        #expect(result.trace.count >= 5 && result.trace.count <= 12, "level \(number) \(result.trace.count)")
        #expect(result.actionsSpent == certifiedLength && result.stars == 3, "level \(number)")
        #expect(core.canReplay(level: number), "level \(number)")
        // The stored trace equals the witness file's actions; its fingerprints are one per action after the opening.
        let stored: ReplayCatalogWitness = try witness(number)
        let level: StarlightSurveyorsLevel = try Core.level(number: number)
        let tutorial: Bool = StarlightSurveyorsTutorialStep.tutorialLevels.contains(number)
        #expect(level.tutorial == tutorial, "level \(number)")
        let offset: Int = tutorial ? 2 : 1
        #expect(stored.number == number && stored.actions == result.trace, "level \(number)")
        try #require(stored.fingerprints.count == result.trace.count + offset, "level \(number)")
        let opening: String = stored.fingerprints[offset - 1]
        let progress: StarlightSurveyorsProgress = core.progress
        checkRefusedOutsideReplay(&core, number: number)
        #expect(core.apply(act("replay.start", [Double(number)])) == .accepted, "level \(number)")
        #expect(core.mode == .replay(level: number) && core.tutorial == .done, "level \(number)")
        #expect(core.replayPosition == 0 && core.replayLength == result.trace.count, "level \(number)")
        let fresh: StarlightSurveyorsPlay = try Core.freshPlay(of: level)
        #expect(core.play == fresh && core.play.fingerprint == opening, "level \(number)")
        #expect(core.progress == progress && core.hint(level: 1) == nil, "level \(number)")
        // A play action during the replay is refused and changes nothing; the tutorial and the sound stay allowed.
        let before: Core = core
        #expect(core.apply(act(actions[0])) == replayRefusal, "level \(number)")
        #expect(core.apply(act("alignment.commit")) == replayRefusal, "level \(number)")
        #expect(core.apply(act("play.undo")) == replayRefusal, "level \(number)")
        #expect(core.apply(act("checkpoint.lock")) == replayRefusal, "level \(number)")
        #expect(core.apply(act("mode.practice")) == replayRefusal, "level \(number)")
        #expect(core.apply(act("level.select", [Double(number)])) == replayRefusal, "level \(number)")
        #expect(core == before && core.replayPosition == 0, "level \(number)")
        #expect(core.apply(act("tutorial.dismiss")) == .accepted && core == before, "level \(number)")
        #expect(core.apply(act("settings.sound", [1])) == .accepted && core.soundOn, "level \(number)")
        #expect(core.apply(act("settings.sound", [0])) == .accepted && core == before, "level \(number)")
        var index: Int = 0
        while index < result.trace.count {
            #expect(core.apply(act("replay.step")) == .accepted, "level \(number) step \(index + 1)")
            #expect(core.play.fingerprint == stored.fingerprints[index + offset], "level \(number) step \(index + 1)")
            #expect(core.replayPosition == index + 1, "level \(number) step \(index + 1)")
            #expect(core.progress == progress && core.mode == .replay(level: number), "level \(number) \(index + 1)")
            index += 1
        }
        #expect(core.play.stage == .won && core.outcome?.code == Core.wonCode, "level \(number)")
        #expect(core.apply(act("replay.step")) == replayEnd, "level \(number)")
        #expect(core.mode == .replay(level: number) && core.progress == progress, "level \(number)")
        #expect(core.replayPosition == result.trace.count, "level \(number)")
        #expect(core.progress.solved[number] == result && core.progress.stars(of: number) == 3, "level \(number)")
        #expect(core.apply(act("replay.stop")) == .accepted, "level \(number)")
        #expect(core.mode == .campaign && core.levelNumber == number && core.progress == progress, "level \(number)")
        #expect(core.replayPosition == 0 && core.replayLength == 0, "level \(number)")
        #expect(core.apply(act("replay.step")) == noReplay, "level \(number)")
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

    /// Levels `first` … `first + 9`: each won in campaign and its stored trace replayed to the recorded fingerprints.
    @Test(arguments: groups)
    func storedTracesOfTenLevelsReplayToTheirRecordedFingerprints(first: Int) async throws {
        var number: Int = first
        while number <= first + 9 {
            try await Self.check(number)
            number += 1
        }
    }
}
