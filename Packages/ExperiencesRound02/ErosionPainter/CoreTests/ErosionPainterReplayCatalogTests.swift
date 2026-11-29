// ErosionPainterReplayCatalogTests — feature 527 (R02-G23-07) T-R02G2307-005 (FR-R02G2307-004, 006;
// SC-R02G2307-004; clarifications Q1, Q4), modelled on feature 517's MyceliumArchitectReplayCatalogTests. Every
// stored trace of the 100 certified levels replays through the adapter: each level is opened by preparing its seed
// (the opening opens every level up to it, none won) and won in campaign with its certified raise, lower, spillway,
// rain and clear actions and the run (a verified result whose trace is those actions and the run, equal to the
// witness's actions); outside a replay `replay.step` and `replay.stop` and a `replay.start` of a level without a
// verified result are refused `r02-g23.no-replay`; then `replay.start [level]` opens a fresh play with the tutorial
// done and the epochs run shown (its fingerprint the witness file's fingerprint before the first action); before every
// step an epoch chosen from seed 2_527 is shown with `erosion.show` (allowed during replay, presentation only; an
// epoch above the epochs run is refused `r02-g23.epoch`), and `replay.step` runs to the end, each step's play
// fingerprint equal to the witness file's recorded fingerprint after that action
// (`docs/games/erosion-painter/levels/NNN.witness.json`, located from this file as ErosionPainterPanelWinTests
// locates it and read with the plain decoder: the fingerprints after begin, after the dismissed tutorial on a tutorial
// level, then one per action) and the epochs run shown again after it; a play action during the replay is refused
// `r02-g23.replay` and changes nothing; the replay ends won, one more step is refused `r02-g23.replay-end`, the
// progress (stars included) never changes, and `replay.stop` returns to campaign at that level with the progress
// unchanged, after which `replay.step` is refused `r02-g23.no-replay` again. The witness files must be present: a
// missing directory fails, never passes silently. Ten groups of ten levels, each well under the 10 s rule (certifying
// a level is cached per process). Explicit types, plain loops, no wall-clock asserts.
import Foundation
import Testing
@testable import ErosionPainterCore
import VisualCoreExperience

@Suite struct ErosionPainterReplayCatalogTests {
    /// The adapter under test.
    typealias Core = ErosionPainterExperienceCore
    /// The kernel action.
    typealias Action = ErosionPainterAction
    /// The adapter's rule codes.
    typealias Rule = ErosionPainterExperienceRule

    /// The repository's witness directory, found from this file (five levels up: CoreTests, ErosionPainter, the
    /// package, Packages).
    private static let witnessDirectory: URL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("docs/games/erosion-painter/levels", isDirectory: true)

    /// The seed that chooses the epoch shown before each replay step.
    static let seed: UInt64 = 2_527

    /// The first level of each group of ten, 1, 11, … 91.
    static let groups: [Int] = [1, 11, 21, 31, 41, 51, 61, 71, 81, 91]

    /// The `r02-g23.no-replay` refusal.
    private static let noReplay: ActionResult = .rejected(.rule(code: Rule.noReplay))

    /// The `r02-g23.replay-end` refusal.
    private static let replayEnd: ActionResult = .rejected(.rule(code: Rule.replayEnd))

    /// The `r02-g23.replay` refusal.
    private static let replayRefusal: ActionResult = .rejected(.rule(code: Rule.replay))

    /// The `r02-g23.epoch` refusal.
    private static let epochRefusal: ActionResult = .rejected(.rule(code: Rule.epoch))

    /// An action of `control` with `values`.
    private static func act(_ control: String, _ values: [Double] = []) -> ExperienceAction {
        ExperienceAction(control: control, values: values, step: 0)
    }

    /// The adapter action of a kernel action.
    private static func act(_ action: Action) -> ExperienceAction {
        switch action {
        case .raise(let cell): return act("cell.raise", [Double(cell.column), Double(cell.row)])
        case .lower(let cell): return act("cell.lower", [Double(cell.column), Double(cell.row)])
        case .spillway(let cell): return act("cell.spillway", [Double(cell.column), Double(cell.row)])
        case .rain(let cell): return act("cell.rain", [Double(cell.column), Double(cell.row)])
        case .clearRain(let cell): return act("cell.clear", [Double(cell.column), Double(cell.row)])
        case .run: return act("erosion.run")
        }
    }

    /// The file name of level `number`'s witness, `NNN.witness.json`.
    private static func witnessName(_ number: Int) -> String {
        String(format: "%03d.witness.json", number)
    }

    /// The stored witness of level `number`, read with the plain decoder.
    private static func witness(_ number: Int) throws -> ErosionPainterWitness {
        let data: Data = try Data(contentsOf: witnessDirectory.appendingPathComponent(witnessName(number)))
        return try JSONDecoder().decode(ErosionPainterWitness.self, from: data)
    }

    /// The certified raise, lower, spillway, rain and clear actions of level `number`, then the run.
    private static func certifiedTrace(_ number: Int) throws -> [Action] {
        var actions: [Action] = Core.arrangementPlan(of: try Core.generated(number: number))
        actions.append(.run)
        return actions
    }

    /// The epoch shown before replay step `index` of level `number`: chosen from ``seed``, 0 … `epochs`.
    private static func shownEpoch(number: Int, index: Int, epochs: Int) -> Int {
        Int((seed + UInt64(number * 31 + index)) % UInt64(epochs + 1))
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
    /// verified result are refused `r02-g23.no-replay` and change nothing.
    private static func checkRefusedOutsideReplay(_ core: inout Core, number: Int) {
        let before: Core = core
        let unsolved: Int = number == 1 ? 2 : 1
        #expect(!core.canReplay(level: unsolved), "level \(number)")
        #expect(core.apply(act("replay.step")) == noReplay, "level \(number)")
        #expect(core.apply(act("replay.stop")) == noReplay, "level \(number)")
        #expect(core.apply(act("replay.start", [Double(unsolved)])) == noReplay, "level \(number)")
        #expect(core == before && !core.isReplaying, "level \(number)")
        #expect(core.replayPosition == 0 && core.replayLength == 0, "level \(number)")
    }

    /// Wins level `number` in campaign, replays its stored trace step by step against the recorded fingerprints and
    /// checks the replay ends won with the epochs run shown and the progress unchanged.
    private static func check(_ number: Int) async throws {
        var core: Core = try await won(number)
        let actions: [Action] = try certifiedTrace(number)
        let result: ErosionPainterProgress.Result = try #require(core.progress.solved[number])
        #expect(result.verified && result.trace == actions, "level \(number)")
        #expect(core.canReplay(level: number), "level \(number)")
        let stored: ErosionPainterWitness = try witness(number)
        #expect(stored.number == number && stored.actions == result.trace, "level \(number)")
        try #require(stored.fingerprints.count > result.trace.count)
        let recorded: [String] = Array(stored.fingerprints.suffix(result.trace.count))
        let opening: String = stored.fingerprints[stored.fingerprints.count - result.trace.count - 1]
        let progress: ErosionPainterProgress = core.progress
        checkRefusedOutsideReplay(&core, number: number)
        #expect(core.apply(act("replay.start", [Double(number)])) == .accepted, "level \(number)")
        #expect(core.mode == .replay(level: number) && core.tutorial == .done, "level \(number)")
        #expect(core.isReplaying && core.replayPosition == 0, "level \(number)")
        #expect(core.shownEpoch == core.play.report.epochs.count, "level \(number)")
        #expect(core.replayLength == result.trace.count, "level \(number)")
        let fresh: ErosionPainterPlay = try Core.freshPlay(of: try Core.level(number: number))
        #expect(core.play == fresh && core.play.fingerprint == opening, "level \(number)")
        #expect(core.progress == progress, "level \(number)")
        // A play action during the replay is refused and changes nothing.
        let before: Core = core
        #expect(core.apply(act(actions[0])) == replayRefusal, "level \(number)")
        #expect(core.apply(act("erosion.run")) == replayRefusal, "level \(number)")
        #expect(core.apply(act("play.undo")) == replayRefusal, "level \(number)")
        #expect(core == before && core.replayPosition == 0, "level \(number)")
        var index: Int = 0
        while index < result.trace.count {
            // An epoch shown (presentation, allowed during replay); one above the epochs run is refused; the step
            // shows the epochs run again.
            let epochs: Int = core.play.report.epochs.count
            let epoch: Int = shownEpoch(number: number, index: index, epochs: epochs)
            #expect(core.apply(act("erosion.show", [Double(epoch)])) == .accepted, "level \(number) step \(index)")
            #expect(core.shownEpoch == epoch, "level \(number) step \(index)")
            if epochs < Core.epochRange.upperBound {
                #expect(core.apply(act("erosion.show", [Double(epochs + 1)])) == epochRefusal,
                        "level \(number) step \(index)")
                #expect(core.shownEpoch == epoch, "level \(number) step \(index)")
            }
            #expect(core.apply(act("replay.step")) == .accepted, "level \(number) step \(index)")
            #expect(core.play.fingerprint == recorded[index], "level \(number) step \(index)")
            #expect(core.shownEpoch == core.play.report.epochs.count, "level \(number) step \(index)")
            #expect(core.replayPosition == index + 1, "level \(number) step \(index)")
            #expect(core.progress == progress, "level \(number) step \(index)")
            index += 1
        }
        #expect(core.play.stage == .won && core.outcome?.code == Core.wonCode, "level \(number)")
        #expect(core.apply(act("replay.step")) == replayEnd, "level \(number)")
        #expect(core.mode == .replay(level: number) && core.progress == progress, "level \(number)")
        #expect(core.shownEpoch == core.play.report.epochs.count, "level \(number)")
        #expect(core.progress.solved[number]?.stars == result.stars, "level \(number)")
        #expect(core.apply(act("replay.stop")) == .accepted, "level \(number)")
        #expect(core.mode == .campaign && core.levelNumber == number && core.progress == progress, "level \(number)")
        #expect(!core.isReplaying && core.apply(act("replay.step")) == noReplay, "level \(number)")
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
