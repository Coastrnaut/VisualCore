// StarlightSurveyorsReplayTests — feature 547 (R02-G25-07) T-R02G2507-007 (FR-R02G2507-004, 006, 007, 008, 009;
// SC-R02G2507-006; clarifications Q1, Q3, Q4; research R13, R14, R15). On the iOS simulator, through the one app's
// session host, ported from Crystal Quarry's feature-537 replay tests with the actions translated to Starlight
// Surveyors' gimbal turns, zoom steps, checkpoint locks and the commit. Replay (Q4): before any win `replay.start` is
// refused (`r02-g25.no-replay`, "There is no saved solution to replay for this level."), as are `replay.step` and
// `replay.stop` outside replay; level 1 (seed 0) is then won in campaign with its certified witness
// (`StarlightSurveyorsWitness(generated:)` of the generated level: its turns, zoom and lock, then `commit`), each
// action sent as its control through `presenter.send` (the shell's port), the play fingerprints equal to the witness's
// (its last `actions.count + 1`: the opening play, begun with its tutorial dismissed, then after each action); the
// stored result is verified with exactly those actions as its trace, and the mirror offers "Replay best solution"
// (`replayAvailable`, value "level 1"); `startReplay(port:)` opens mode `replay(level: 1)` on a fresh play with the
// tutorial done (the panel reads "Step 0 of n", Step "step 0 of n", Stop replay "n steps"), announced as
// `after(old:new:)` names it ("Level 1, band 1, replay."); every `stepReplay(port:)` is accepted, reproduces the
// witness fingerprint of that action, routes exactly `after(old:new:)` (the last one the win without stars) and moves
// the mirror's position; the replay ends won and the first frame after the commit step is drawn at crystal fraction 0
// with the crystallization's start noted (`crystalStart`); one step past the end is refused ("The replay is over.",
// shown, announced and logged by bare code); `stopReplay(port:)` returns to the campaign at level 1. During replay
// inspection, the orbit's reset and the view stay available (presentation only, the digest unchanged), "Hint" shows the
// no-hint line, `tutorial.dismiss` and `settings.sound` stay allowed, and every other control is refused with
// `r02-g25.replay` ("Stop the replay first."), each logged by bare code in `refusalLog`; the progress never changes
// during replay, a restart and a stop (its encoding included). A save made mid-way through a replay
// (`snapshotPayload()` after one step) restores (`StarlightSurveyorsExperienceCore.restore(payload:seed:)`) the replay
// at that step, which a fresh presenter shows and which steps on to the won end with the witness's fingerprints; the
// same save naming another level is refused `damaged`; with its result's stars edited it returns to the campaign at
// level 1 and a fresh presenter announces "1 saved result could not be checked and was removed." exactly once, as
// `state`. Sound (Q1): a fresh presenter describing a core restored with `"sound": true` applies the choice at its
// first describe, and the Sound button's path `saveSound(on:port:)` sends `settings.sound [1]` / `[0]` (the core's
// choice follows, the digest does not change, nothing is announced, a reopened save applies it again). The panel's
// Replay, Step, Stop replay and position carry a label and a value, each identifier is used once; the native actions
// cover the four new controls. The stored schema examples of the app registry come with R02-G25-09, not here. The
// controls are off screen, so no audio starts. The feature's seeded streams (seed 5_470) live in the host tests; these
// tests play the certified level 1 (seed 0). Synthetic data, explicit timestamps (the recorder's hand-moved clock),
// explicit types, plain loops, no nested closure literals, no sleep, no wall-clock assertion; each test short (well
// under 10 s).
#if os(iOS)
@testable import StarlightSurveyorsCore
@testable import StarlightSurveyorsExperience
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreSimulation
import VisualCoreUI

/// Helpers of the Starlight Surveyors replay tests (feature 547).
@MainActor
enum StarlightSurveyorsReplayScript {
    /// The shell of the tests.
    typealias Shell = StarlightSurveyorsTest.Shell
    /// The experience core.
    typealias Core = StarlightSurveyorsExperienceCore
    /// The feedback plan.
    typealias Plan = StarlightSurveyorsFeedbackPlan
    /// The accessibility helpers (open, record, refused).
    typealias Access = StarlightSurveyorsA11y
    /// A kernel action.
    typealias Action = StarlightSurveyorsAction

    /// The daily date sent during replay (a valid date; the core refuses the control before reading it).
    nonisolated static let dailyDate: [Double] = [2027, 1, 1]

    /// The certified witness of level `number`: its actions (the certified plan, then the commit) and the play
    /// fingerprints of a fresh adapter play (begun, the tutorial dismissed on a tutorial level) and after each action
    /// (`actions.count + 1` fingerprints, the witness's last ones).
    static func witness(_ number: Int) throws -> (actions: [Action], fingerprints: [String]) {
        let made: StarlightSurveyorsWitness = StarlightSurveyorsWitness(generated: try Core.generated(number: number))
        let plan: [Action] = try StarlightSurveyorsTest.committedPlan(number)
        try #require(plan.count > 1, "level \(number) has a certified plan")
        #expect(made.actions == plan, "the witness is the certified plan, then the commit")
        try #require(made.fingerprints.count >= made.actions.count + 1)
        let prints: [String] = Array(made.fingerprints.suffix(made.actions.count + 1))
        return (made.actions, prints)
    }

    /// Describes the current core of `shell` again (describing the same state twice routes nothing) so the mirror
    /// reads the current state; returns that core.
    @discardableResult
    static func describe(_ shell: Shell) throws -> Core {
        let core: Core = try StarlightSurveyorsTest.core(shell)
        _ = shell.presenter.describe(core)
        return core
    }

    /// Wins the current level of `shell` with `actions` through `presenter.send` (the path of the controls); returns
    /// the play fingerprints before the first action and after each one.
    static func win(_ shell: Shell, actions: [Action]) throws -> [String] {
        let first: Core = try StarlightSurveyorsTest.core(shell)
        var fingerprints: [String] = [first.play.fingerprint]
        for action in actions {
            let sent: (control: String, values: [Double]) = StarlightSurveyorsTest.control(action)
            let result: ActionResult = shell.presenter.send(sent.control, sent.values, port: shell.port)
            #expect(result == .accepted, "\(sent.control) \(sent.values): \(result.code)")
            let core: Core = try describe(shell)
            fingerprints.append(core.play.fingerprint)
        }
        let won: Core = try StarlightSurveyorsTest.core(shell)
        #expect(won.play.stage == .won, "\(won.play.stage)")
        return fingerprints
    }

    /// Quiets `presenter`'s feedback route, puts its feedback clock at 0 and takes its controls off screen.
    static func quietOffScreen(_ presenter: StarlightSurveyorsPresenter) {
        Access.quiet(presenter)
        // The setup routes on a feedback clock at 0, so the recorder's clock (from 100) is past any outcome hold.
        presenter.feedbackClock = { 0 }
        presenter.controlsDisappeared()
    }

    /// Opens level 1, wins it in campaign with its witness and starts its replay; returns the shell, the witness and
    /// the won core (the presenter's feedback route is quiet and the controls are off screen).
    static func replaying(_ session: ExperienceSession) async throws
        -> (shell: Shell, actions: [Action], prints: [String], won: Core) {
        let shell: Shell = try await Access.open(session, seed: 0)
        quietOffScreen(shell.presenter)
        let made: (actions: [Action], fingerprints: [String]) = try witness(1)
        _ = try win(shell, actions: made.actions)
        let won: Core = try StarlightSurveyorsTest.core(shell)
        let started: ActionResult = shell.presenter.startReplay(port: shell.port)
        #expect(started == .accepted, "\(started.code)")
        let opened: Core = try describe(shell)
        #expect(opened.mode == .replay(level: 1))
        return (shell, made.actions, made.fingerprints, won)
    }

    /// `payload` with the top-level `key` set to `value` (sorted keys).
    static func payload(_ payload: Data, setting key: String, to value: Any) throws -> Data {
        let decoded: Any = try JSONSerialization.jsonObject(with: payload)
        var object: [String: Any] = try #require(decoded as? [String: Any])
        object[key] = value
        return try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])
    }

    /// `payload` with the stars of the saved result of `level` changed to `stars` (sorted keys).
    static func payload(_ payload: Data, level: Int, stars: Int) throws -> Data {
        let decoded: Any = try JSONSerialization.jsonObject(with: payload)
        var object: [String: Any] = try #require(decoded as? [String: Any])
        var progress: [String: Any] = try #require(object["progress"] as? [String: Any])
        let solved: [Any] = try #require(progress["solved"] as? [Any])
        var edited: [Any] = []
        for entry in solved {
            var result: [String: Any] = try #require(entry as? [String: Any])
            if result["level"] as? Int == level { result["stars"] = stars }
            edited.append(result)
        }
        progress["solved"] = edited
        object["progress"] = progress
        return try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])
    }

    /// A presenter outside any shell with the controls off screen (no player is made) and a quiet feedback route.
    static func freshPresenter() -> StarlightSurveyorsPresenter {
        let presenter: StarlightSurveyorsPresenter = StarlightSurveyorsPresenter(reduceMotion: false,
                                                                                 reduceFlashing: false)
        quietOffScreen(presenter)
        return presenter
    }

    /// How many times `text` appears in `texts`.
    static func count(_ text: String, in texts: [String]) -> Int {
        var found: Int = 0
        for entry in texts where entry == text { found += 1 }
        return found
    }

    /// The texts of the presenter's feedback log, in order.
    static func logTexts(_ presenter: StarlightSurveyorsPresenter) -> [String] {
        var texts: [String] = []
        for entry in presenter.feedbackLog {
            if let text = entry.text { texts.append(text) }
        }
        return texts
    }

    /// The win announcement of a replayed play that spent `spent` turns and zooms: the win without stars.
    static func replayWinText(spent: Int) -> String {
        let words: String = spent == 1 ? "1 turn or zoom" : "\(spent) turns and zooms"
        return Plan.wonText + " Level won spending " + words + "."
    }

    /// Expects the mirror's replay state and the panel's position line and Step and Stop replay values for position
    /// `position` of `length`.
    static func expectPanel(_ mirror: StarlightSurveyorsMirror, position: Int, length: Int,
                            sourceLocation: SourceLocation = #_sourceLocation) {
        #expect(mirror.replaying, sourceLocation: sourceLocation)
        #expect(mirror.replayAvailable == false, "no replay is offered during a replay", sourceLocation: sourceLocation)
        #expect(mirror.replayPosition == position, sourceLocation: sourceLocation)
        #expect(mirror.replayLength == length, sourceLocation: sourceLocation)
        #expect(mirror.replayPositionLabel == "Step \(position) of \(length)", sourceLocation: sourceLocation)
        #expect(mirror.replayStepValue == "step \(position) of \(length)", sourceLocation: sourceLocation)
        let steps: String = length == 1 ? "1 step" : "\(length) steps"
        #expect(mirror.replayStopValue == steps, sourceLocation: sourceLocation)
    }
}

/// The replay, mid-way save, dropped-results and saved-sound tests of Starlight Surveyors' experience (feature 547).
@MainActor
@Suite(.serialized) struct StarlightSurveyorsReplayTests {
    /// The accessibility helpers.
    typealias Access = StarlightSurveyorsA11y
    /// The replay helpers.
    typealias Script = StarlightSurveyorsReplayScript
    /// The experience core.
    typealias Core = StarlightSurveyorsExperienceCore
    /// The feedback plan.
    typealias Plan = StarlightSurveyorsFeedbackPlan
    /// A feedback log entry.
    typealias Entry = StarlightSurveyorsFeedbackEntry
    /// The adapter's rule codes.
    typealias Rule = StarlightSurveyorsExperienceRule
    /// The presenter.
    typealias Presenter = StarlightSurveyorsPresenter
    /// The mirror.
    typealias Mirror = StarlightSurveyorsMirror
    /// A kernel action.
    typealias Action = StarlightSurveyorsAction

    // MARK: Replay through the panel (clarification Q4; SC-R02G2507-006)

    /// Level 1 won in campaign with its certified witness, then replayed step by step through the panel's path: every
    /// step accepted with the witness's fingerprint, announced as `after(old:new:)` names it, the mirror's position
    /// following; a won end without stars whose crystallization starts at the next frame; a step past the end refused
    /// in words and logged; Stop replay returns to the campaign at level 1. Before the win there is nothing to replay.
    @Test func replayOfLevelOneStepByStepEndsWon() async throws {
        let session: ExperienceSession = ExperienceSession()
        defer { session.close() }
        let shell: Script.Shell = try await Access.open(session, seed: 0)
        let presenter: Presenter = shell.presenter
        presenter.controlsDisappeared()
        let opening: Core = try Access.core(shell)
        #expect(opening.levelNumber == 1)
        #expect(opening.mode == .campaign)
        #expect(presenter.mirror.replayAvailable == false, "nothing is stored before the first win")
        #expect(presenter.mirror.replaying == false)

        // Nothing to replay yet: Replay, Step and Stop are refused in words and logged by bare code.
        let early: Access.Recorder = Access.record(presenter)
        let none: (plan: Plan, code: String) = try Access.sendRefused(shell, early, "replay.start", [1])
        #expect(none.code == Rule.noReplay, "\(none.code)")
        #expect(none.plan.text == "There is no saved solution to replay for this level.")
        #expect(presenter.refusalLog.last == StarlightSurveyorsRefusalEntry(code: Rule.noReplay, levelNumber: 1))
        let stray: (plan: Plan, code: String) = try Access.sendRefused(shell, early, "replay.step", [])
        #expect(stray.code == Rule.noReplay, "\(stray.code)")
        let strayStop: (plan: Plan, code: String) = try Access.sendRefused(shell, early, "replay.stop", [])
        #expect(strayStop.code == Rule.noReplay, "\(strayStop.code)")
        Script.quietOffScreen(presenter)

        let witness: (actions: [Action], fingerprints: [String]) = try Script.witness(1)
        let actions: [Action] = witness.actions
        #expect(opening.play.fingerprint == witness.fingerprints[0], "the opening is the witness's start")
        let fingerprints: [String] = try Script.win(shell, actions: actions)
        #expect(fingerprints == witness.fingerprints, "the campaign win plays like the witness")
        let won: Core = try Access.core(shell)
        #expect(won.levelNumber == 1, "a campaign win stays on the level won")
        #expect(won.mode == .campaign)
        let stored: StarlightSurveyorsProgress.Result = try #require(won.progress.solved[1])
        #expect(stored.verified)
        #expect(stored.trace == actions, "the trace is the witness's turns, zoom, lock and commit")
        let length: Int = stored.trace.count
        let starsBefore: [Int: Int] = presenter.mirror.stars
        #expect(starsBefore[1] == stored.stars)
        #expect(won.canReplay(level: 1))
        #expect(presenter.mirror.replayAvailable, "the panel offers Replay best solution")
        #expect(presenter.mirror.replayValue == "level 1")
        #expect(presenter.mirror.replaying == false)
        #expect(presenter.mirror.replayPosition == 0)
        #expect(presenter.mirror.replayLength == 0)

        // From here every routed plan is recorded.
        let recorder: Access.Recorder = Access.record(presenter)

        // Start: a fresh play of level 1 in replay mode, announced as a level change.
        recorder.clock.advance()
        let logBeforeStart: Int = presenter.feedbackLog.count
        let started: ActionResult = presenter.startReplay(port: shell.port)
        #expect(started == .accepted, "\(started.code)")
        let opened: Core = try Script.describe(shell)
        #expect(opened.mode == .replay(level: 1))
        #expect(opened.levelNumber == 1)
        #expect(opened.replayPosition == 0, "a fresh play holds no turn, zoom, lock or commit record")
        #expect(opened.replayLength == length)
        #expect(opened.tutorial == .done, "the tutorial is done in replay")
        #expect(opened.play.fingerprint == witness.fingerprints[0], "the replay starts where the witness starts")
        #expect(opened.play.level.budget == won.play.level.budget, "the replay plays with the campaign budget")
        #expect(opened.progress == won.progress)
        let startPlan: Plan = Plan.after(old: won, new: opened)
        let band: Int = StarlightSurveyorsProgress.band(of: 1)
        #expect(startPlan.text == "Level 1, band \(band), replay.", "\(startPlan.text ?? "nil")")
        #expect(presenter.feedbackLog.count == logBeforeStart + 1, "the start routes one plan")
        #expect(presenter.feedbackLog.last == Entry(startPlan))
        #expect(recorder.announcements.announced.last == startPlan.text)
        Script.expectPanel(presenter.mirror, position: 0, length: length)
        #expect(presenter.mirror.mode == .replay(level: 1))
        #expect(presenter.mirror.modeLabel == "Mode: replay")
        #expect(Mirror.modeName(.replay(level: 1)) == Plan.modeName(.replay(level: 1)))

        // Every step reproduces the witness's fingerprint and is announced like the action it applies.
        var previous: Core = opened
        for k in 1...length {
            recorder.clock.advance()
            let logBefore: Int = presenter.feedbackLog.count
            let stepped: ActionResult = presenter.stepReplay(port: shell.port)
            #expect(stepped == .accepted, "step \(k): \(stepped.code)")
            let core: Core = try Script.describe(shell)
            #expect(core.mode == .replay(level: 1))
            #expect(core.replayPosition == k, "step \(k): one turn, zoom, lock or commit record per step")
            #expect(core.play.fingerprint == witness.fingerprints[k], "step \(k): the witness's fingerprint")
            #expect(core.play.fingerprint == fingerprints[k], "step \(k): the campaign play's fingerprint")
            #expect(core.progress == won.progress, "step \(k): replay never records")
            let plan: Plan = Plan.after(old: previous, new: core)
            if plan == Plan.none {
                #expect(presenter.feedbackLog.count == logBefore, "step \(k): nothing planned, nothing routed")
            } else {
                #expect(presenter.feedbackLog.count == logBefore + 1, "step \(k) routes one plan")
                #expect(presenter.feedbackLog.last == Entry(plan), "step \(k): the plan of the action applied")
                #expect(recorder.announcements.announced.last == plan.text, "step \(k)")
            }
            if k < length {
                #expect(core.play.stage == .playing, "step \(k): not over before the commit")
            } else {
                #expect(core.play.stage == .won, "step \(k): the commit wins")
                let spent: Int = StarlightSurveyorsProgress.actionsSpent(core.play)
                #expect(plan.text == Script.replayWinText(spent: spent), "\(plan.text ?? "nil")")
                #expect(plan.text?.contains("stars") == false, "a replayed win claims no stars")
                #expect(plan.kind == .outcome)
                #expect(plan.haptic == .success)
            }
            Script.expectPanel(presenter.mirror, position: k, length: length)
            #expect(presenter.mirror.message == nil)
            previous = core
        }

        // The commit step's crystallization starts at the next frame drawn (f = 0 then), as after any won commit.
        try StarlightSurveyorsTest.draw(session)
        let finished: Core = try Access.core(shell)
        #expect(finished.play.stage == .won, "the replay ends won")
        #expect(finished.play.fingerprint == won.play.fingerprint)
        #expect(presenter.lastSnapshot?.crystalFraction == 0, "the first frame after the commit step is drawn at f = 0")
        #expect(presenter.crystalStart != nil, "the crystallization's start is noted at that frame")
        #expect(finished.progress == won.progress, "replay never changes progress")
        #expect(presenter.mirror.stars == starsBefore, "the replayed win claims no stars")

        // One step past the end is refused, shown, announced and logged by bare code.
        let past: (plan: Plan, code: String) = try Access.sendRefused(shell, recorder, "replay.step", [])
        #expect(past.code == Rule.replayEnd, "\(past.code)")
        #expect(past.plan.text == "The replay is over.")
        #expect(presenter.mirror.message == "The replay is over.")
        #expect(presenter.refusalLog.last?.code == Rule.replayEnd)
        Script.expectPanel(presenter.mirror, position: length, length: length)

        // Stop: back to the campaign at level 1, the replay offered again, the progress unchanged.
        recorder.clock.advance()
        let stopped: ActionResult = presenter.stopReplay(port: shell.port)
        #expect(stopped == .accepted, "\(stopped.code)")
        let campaign: Core = try Script.describe(shell)
        #expect(campaign.mode == .campaign)
        #expect(campaign.levelNumber == 1)
        #expect(campaign.replayPosition == 0)
        #expect(campaign.progress == won.progress)
        #expect(presenter.feedbackLog.last == Entry(Plan.after(old: finished, new: campaign)))
        #expect(presenter.mirror.replaying == false)
        #expect(presenter.mirror.replayAvailable)
        #expect(presenter.mirror.replayPosition == 0)
        #expect(presenter.mirror.replayLength == 0)
        #expect(presenter.mirror.message == nil)
        #expect(presenter.mirror.mode == .campaign)
        #expect(presenter.mirror.stars == starsBefore)
    }

    /// During replay inspection, the orbit's reset and the view stay available (presentation only), "Hint" shows the
    /// no-hint line, `tutorial.dismiss` and `settings.sound` stay allowed, and every other control is refused with
    /// `r02-g25.replay` ("Stop the replay first.", shown, announced, an error haptic, logged by bare code), changing
    /// nothing, the progress included; through every step, a restart and a stop the progress and its encoding stay.
    @Test func otherActionsRefusedDuringReplayAndProgressUnchanged() async throws {
        let session: ExperienceSession = ExperienceSession()
        defer { session.close() }
        let state = try await Script.replaying(session)
        let shell: Script.Shell = state.shell
        let presenter: Presenter = shell.presenter
        let encoded: Data = try state.won.progress.encoded()
        let stepped: ActionResult = presenter.stepReplay(port: shell.port)
        #expect(stepped == .accepted, "\(stepped.code)")
        let before: Core = try Script.describe(shell)
        #expect(before.replayPosition == 1)
        #expect(before.play.fingerprint == state.prints[1])
        let digest: String = try StarlightSurveyorsTest.digest(shell)

        // Inspection and the view: presentation only, nothing sent.
        let star: StarlightSurveyorsInspection = StarlightSurveyorsInspection.star(0)
        presenter.inspect(star)
        #expect(presenter.inspected == star)
        presenter.inspect(nil)
        #expect(presenter.inspected == nil)
        presenter.resetView()
        #expect(presenter.mirror.orbited == false)
        #expect(try StarlightSurveyorsTest.digest(shell) == digest, "inspection and the view never change the digest")
        presenter.showHint()
        #expect(presenter.mirror.hintText == Presenter.noHintText, "the hint shows nothing during replay")
        #expect(presenter.hintSearch == nil, "no hint search runs during replay")
        #expect(before.hint(level: 1) == nil, "the core gives no hint in replay")
        let dismissed: ActionResult = presenter.dismissTutorial(port: shell.port)
        #expect(dismissed == .accepted, "tutorial.dismiss stays allowed: \(dismissed.code)")

        // Every other control is refused in the replay words.
        let recorder: Access.Recorder = Access.record(presenter)
        let next: (control: String, values: [Double]) = StarlightSurveyorsTest.control(state.actions[1])
        var refusals: [(control: String, values: [Double])] = [next]
        refusals.append(("gimbal.turn", [0, 1]))
        refusals.append(("zoom.step", [1]))
        refusals.append(("checkpoint.lock", []))
        refusals.append(("checkpoint.unlock", []))
        refusals.append(("alignment.commit", []))
        refusals.append(("play.undo", []))
        refusals.append(("play.redo", []))
        refusals.append(("level.next", []))
        refusals.append(("level.select", [1]))
        refusals.append(("mode.practice", []))
        refusals.append(("mode.campaign", []))
        refusals.append(("mode.daily", Script.dailyDate))
        for refusal in refusals {
            let refused: (plan: Plan, code: String) = try Access.sendRefused(shell, recorder, refusal.control,
                                                                             refusal.values)
            #expect(refused.plan.text == "Stop the replay first.", "\(refusal.control)")
            #expect(refused.code == Rule.replay, "\(refusal.control): \(refused.code)")
            let logged: StarlightSurveyorsRefusalEntry = try #require(presenter.refusalLog.last)
            #expect(logged == StarlightSurveyorsRefusalEntry(code: Rule.replay, levelNumber: 1), "\(refusal.control)")
        }
        #expect(Plan.refusalText(code: Rule.replay) == "Stop the replay first.")
        let after: Core = try Access.core(shell)
        #expect(after == before, "a refused action changes nothing")
        #expect(try after.progress.encoded() == encoded, "the replay never changes progress")
        #expect(presenter.mirror.replaying)
        #expect(presenter.mirror.replayPosition == 1)
        #expect(presenter.mirror.replayLength == state.actions.count)

        // The sound setting stays allowed during replay and is not in the digest.
        let soundOn: ActionResult = presenter.saveSound(on: true, port: shell.port)
        #expect(soundOn == .accepted, "\(soundOn.code)")
        let sounding: Core = try Script.describe(shell)
        #expect(sounding.soundOn)
        #expect(sounding.mode == .replay(level: 1))
        #expect(presenter.mirror.soundOn)
        let soundOff: ActionResult = presenter.saveSound(on: false, port: shell.port)
        #expect(soundOff == .accepted, "\(soundOff.code)")
        let quiet: Core = try Script.describe(shell)
        #expect(quiet.soundOn == false)
        #expect(presenter.mirror.soundOn == false)
        #expect(try StarlightSurveyorsTest.digest(shell) == digest, "the sound choice is not in the digest")

        // The remaining steps, a restart and a stop keep the progress and its encoding.
        for k in 2...state.actions.count {
            let step: ActionResult = presenter.stepReplay(port: shell.port)
            #expect(step == .accepted, "step \(k): \(step.code)")
            let core: Core = try Script.describe(shell)
            #expect(core.play.fingerprint == state.prints[k], "step \(k): the witness's fingerprint")
            #expect(try core.progress.encoded() == encoded, "step \(k): the encoding is unchanged")
        }
        #expect(try Access.core(shell).play.stage == .won)
        let restarted: ActionResult = presenter.startReplay(port: shell.port)
        #expect(restarted == .accepted, "\(restarted.code)")
        let fresh: Core = try Script.describe(shell)
        #expect(fresh.mode == .replay(level: 1))
        #expect(fresh.replayPosition == 0)
        #expect(fresh.play.fingerprint == state.prints[0])
        #expect(try fresh.progress.encoded() == encoded)
        Script.expectPanel(presenter.mirror, position: 0, length: state.actions.count)
        let stopped: ActionResult = presenter.stopReplay(port: shell.port)
        #expect(stopped == .accepted, "\(stopped.code)")
        let campaign: Core = try Script.describe(shell)
        #expect(campaign.mode == .campaign)
        #expect(campaign.levelNumber == 1)
        #expect(try campaign.progress.encoded() == encoded, "stopping the replay keeps the progress")
        #expect(presenter.mirror.frontier == state.won.progress.frontier)
    }

    // MARK: A save during a replay (clarifications Q3, Q4)

    /// A save made after one replay step restores the replay at that step (shown by a fresh presenter) and steps on to
    /// the won end with the witness's fingerprints; the same save naming another level is refused `damaged`; with its
    /// result's stars edited the result is dropped, the replay returns to the campaign at level 1 and a fresh presenter
    /// announces the dropped result exactly once, as `state`.
    @Test func aMidwaySaveRestoresTheReplay() async throws {
        let session: ExperienceSession = ExperienceSession()
        defer { session.close() }
        let state = try await Script.replaying(session)
        let shell: Script.Shell = state.shell
        let stepped: ActionResult = shell.presenter.stepReplay(port: shell.port)
        #expect(stepped == .accepted, "\(stepped.code)")
        let midway: Core = try Script.describe(shell)
        let payload: Data = try midway.snapshotPayload()

        // The save restores the replay at step 1.
        var restored: Core = try Core.restore(payload: payload, seed: 0)
        #expect(restored.mode == .replay(level: 1))
        #expect(restored.levelNumber == 1)
        #expect(restored.replayPosition == 1)
        #expect(restored.replayLength == state.actions.count)
        #expect(restored.play.fingerprint == state.prints[1])
        #expect(restored.progress == state.won.progress)
        #expect(restored.reconciliationDropped == 0)
        #expect(restored == midway, "the restored replay equals the saved one")
        let shown: Presenter = Script.freshPresenter()
        _ = shown.describe(restored)
        Script.expectPanel(shown.mirror, position: 1, length: state.actions.count)
        #expect(shown.mirror.modeLabel == "Mode: replay")
        #expect(shown.droppedAnnounced == false)

        // It steps on to the won end with the witness's fingerprints.
        for k in 2...state.actions.count {
            let result: ActionResult = restored.apply(ExperienceAction(control: "replay.step", values: [], step: 0))
            #expect(result == .accepted, "step \(k): \(result.code)")
            #expect(restored.play.fingerprint == state.prints[k], "step \(k): the witness's fingerprint")
        }
        #expect(restored.play.stage == .won, "the restored replay ends won")
        #expect(restored.progress == state.won.progress)

        // The same save naming another level is damaged.
        var otherMode: [String: Any] = [:]
        otherMode["level"] = 2
        otherMode["mode"] = "replay"
        let misnamed: Data = try Script.payload(payload, setting: "mode", to: otherMode)
        #expect(throws: StarlightSurveyorsRestoreRefusal.damaged) {
            _ = try Core.restore(payload: misnamed, seed: 0)
        }

        // The same save with its result's stars edited: dropped, back to the campaign, announced once.
        let stars: Int = try #require(state.won.progress.solved[1]?.stars)
        let edited: Data = try Script.payload(payload, level: 1, stars: stars == 3 ? 2 : 3)
        let reconciled: Core = try Core.restore(payload: edited, seed: 0)
        #expect(reconciled.reconciliationDropped == 1)
        #expect(reconciled.progress.solved[1] == nil, "the edited result is dropped")
        #expect(reconciled.progress.frontier == state.won.progress.frontier, "the frontier is restored as saved")
        #expect(reconciled.mode == .campaign, "a replay whose result was dropped returns to the campaign")
        #expect(reconciled.levelNumber == 1)
        let expected: String = "1 saved result could not be checked and was removed."
        #expect(Presenter.droppedText(1) == expected)
        #expect(Presenter.droppedText(2) == "2 saved results could not be checked and were removed.")
        #expect(Presenter.droppedText(0).isEmpty)
        #expect(Presenter.droppedPlan(0) == Plan.none)
        let presenter: Presenter = Script.freshPresenter()
        let recorder: Access.Recorder = Access.record(presenter)
        recorder.clock.advance()
        _ = presenter.describe(reconciled)
        recorder.clock.advance()
        _ = presenter.describe(reconciled)
        #expect(presenter.mirror.replayAvailable == false, "a dropped result cannot be replayed")
        #expect(presenter.mirror.replaying == false)
        recorder.clock.advance()
        _ = presenter.describe(restored)
        recorder.clock.advance()
        presenter.feedback.flush()
        #expect(presenter.droppedAnnounced)
        #expect(Script.count(expected, in: Script.logTexts(presenter)) == 1, "\(Script.logTexts(presenter))")
        #expect(presenter.feedbackLog.contains(Entry(Presenter.droppedPlan(1))))
        var stateKinds: Int = 0
        var otherKinds: Int = 0
        for entry in presenter.feedbackLog where entry.text == expected {
            if entry.kind == .state && entry.haptic == nil && entry.trigger == Presenter.droppedTrigger {
                stateKinds += 1
            } else {
                otherKinds += 1
            }
        }
        #expect(stateKinds == 1, "announced as state, without a haptic")
        #expect(otherKinds == 0)
        let said: Int = Script.count(expected, in: recorder.announcements.announced)
        #expect(said == 1, "\(recorder.announcements.announced)")
    }

    // MARK: Sound choice (clarification Q1; FR-R02G2507-007)

    /// A fresh presenter describing a core restored with `"sound": true` applies the choice at its first describe (off
    /// screen, nothing plays); the Sound button's path `saveSound(on:port:)` sends `settings.sound [1]` and `[0]`: the
    /// core's and the mirror's choice follow (as a bare core applying the same action), the digest does not change,
    /// nothing is announced and a reopened save applies the choice again.
    @Test func savedSoundChoiceFollowsTheState() async throws {
        // The saved choice applied on open.
        let base: Core = try Core.opening(number: 1)
        #expect(base.soundOn == false, "the sound is off by default")
        let edited: Data = try Script.payload(try base.snapshotPayload(), setting: "sound", to: true)
        let restored: Core = try Core.restore(payload: edited, seed: 0)
        #expect(restored.soundOn)
        let fresh: Presenter = Script.freshPresenter()
        #expect(fresh.mirror.soundOn == false)
        #expect(fresh.sound.wanted == false)
        _ = fresh.describe(restored)
        #expect(fresh.mirror.soundOn, "the restored choice is applied")
        #expect(fresh.sound.wanted)
        #expect(fresh.sound.recipe == Presenter.recipe(restored), "the loop holds the opened play's recipe")
        #expect(fresh.sound.shouldPlay == false, "off screen, nothing plays")
        #expect(fresh.sound.playersMade == 0)
        #expect(fresh.feedbackLog.isEmpty, "applying the saved choice is not announced")

        // A saved choice of off is applied on open too (a presenter-held choice does not survive the state).
        let offPresenter: Presenter = Script.freshPresenter()
        offPresenter.setSound(on: true)
        _ = offPresenter.describe(base)
        #expect(offPresenter.mirror.soundOn == false, "the state's choice wins at the first describe")
        #expect(offPresenter.sound.wanted == false)

        // The Sound button's path through the shell's port.
        let session: ExperienceSession = ExperienceSession()
        defer { session.close() }
        let shell: Script.Shell = try await Access.open(session, seed: 0)
        let presenter: Presenter = shell.presenter
        Script.quietOffScreen(presenter)
        let before: Core = try Access.core(shell)
        #expect(before.soundOn == false)
        #expect(presenter.mirror.soundOn == false)
        let digest: String = try StarlightSurveyorsTest.digest(shell)
        let logBefore: Int = presenter.feedbackLog.count

        let saved: ActionResult = presenter.saveSound(on: true, port: shell.port)
        #expect(saved == .accepted, "\(saved.code)")
        let on: Core = try Script.describe(shell)
        var bare: Core = before
        let bareResult: ActionResult = bare.apply(ExperienceAction(control: "settings.sound", values: [1], step: 0))
        #expect(bareResult == .accepted, "\(bareResult.code)")
        #expect(on == bare, "saveSound sends settings.sound [1]")
        #expect(on.soundOn)
        #expect(presenter.mirror.soundOn)
        #expect(presenter.sound.wanted)
        #expect(presenter.sound.shouldPlay == false, "off screen, nothing plays")
        #expect(presenter.feedbackLog.count == logBefore, "the sound choice is not announced")
        #expect(try StarlightSurveyorsTest.digest(shell) == digest, "the sound choice is not in the digest")
        #expect(on.play.fingerprint == before.play.fingerprint)
        #expect(on.progress == before.progress)
        let reopened: Core = try Core.restore(payload: try on.snapshotPayload(), seed: 0)
        #expect(reopened.soundOn, "the saved choice is in the snapshot")
        let second: Presenter = Script.freshPresenter()
        _ = second.describe(reopened)
        #expect(second.mirror.soundOn, "the saved choice is applied when the experience opens again")
        #expect(second.sound.wanted)

        let cleared: ActionResult = presenter.saveSound(on: false, port: shell.port)
        #expect(cleared == .accepted, "\(cleared.code)")
        let off: Core = try Script.describe(shell)
        #expect(off.soundOn == false, "saveSound sends settings.sound [0]")
        #expect(off == before)
        #expect(presenter.mirror.soundOn == false)
        #expect(presenter.sound.wanted == false)
        #expect(try StarlightSurveyorsTest.digest(shell) == digest)
    }

    // MARK: The panel (FR-R02G2507-008)

    /// Replay, Step, Stop replay and the replay position carry a label and a value in the panel's source, each
    /// identifier used once; the Sound button saves through `settings.sound`; Buttons only; the new identifiers are
    /// listed once; the native actions cover the four new controls.
    @Test func replayControlsHaveLabelsValuesAndNativeActions() throws {
        let source: String = try Access.panelSource()
        let names: [String] = ["replay", "replay-step", "replay-stop", "replay-position"]
        for name in names {
            let run: Substring? = Access.modifierRun(name, in: source)
            #expect(run != nil, "\(name) has its identifier")
            #expect(run?.contains(".accessibilityLabel(") == true, "\(name) has a label")
            #expect(run?.contains(".accessibilityValue(") == true, "\(name) has a value")
            let marker: String = "port.identifier(\"" + name + "\")"
            #expect(source.components(separatedBy: marker).count == 2, "\(name) is used once")
        }
        for name in ["replay", "replay-step", "replay-stop"] {
            #expect(Access.modifierRun(name, in: source)?.contains("Button(") == true, "\(name) is a Button")
        }
        #expect(Access.modifierRun("replay", in: source)?.contains("mirror.replayValue") == true)
        #expect(Access.modifierRun("replay-step", in: source)?.contains("mirror.replayStepValue") == true)
        #expect(Access.modifierRun("replay-stop", in: source)?.contains("mirror.replayStopValue") == true)
        #expect(Access.modifierRun("replay-position", in: source)?.contains("mirror.replayPositionLabel") == true)
        #expect(source.contains("presenter.saveSound(on: on, port: port)"))
        #expect(Access.modifierRun("sound", in: source)?.contains("saveSound(on: !mirror.soundOn)") == true)
        #expect(!source.contains("Toggle("), "Buttons only")
        #expect(!source.contains(".pickerStyle(.segmented)"), "never a segmented picker")
        let listed: [String] = StarlightSurveyorsControls.identifierNames
        #expect(Set(listed).count == listed.count, "every identifier name is listed once")
        for name in names + ["sound"] {
            #expect(listed.contains(name), "\(name) is listed")
        }
        let presenter: Presenter = Presenter(reduceMotion: false, reduceFlashing: false)
        let added: Set<String> = ["replay.start", "replay.step", "replay.stop", "settings.sound"]
        #expect(added.isSubset(of: presenter.nativeActions))
        #expect(presenter.nativeActions == Set(Core.actionIDs))
        let mirror: Mirror = presenter.mirror
        mirror.replayPosition = 1
        mirror.replayLength = 1
        #expect(mirror.replayPositionLabel == "Step 1 of 1")
        #expect(mirror.replayStepValue == "step 1 of 1")
        #expect(mirror.replayStopValue == "1 step")
        mirror.replayPosition = 2
        mirror.replayLength = 3
        #expect(mirror.replayPositionLabel == "Step 2 of 3")
        #expect(mirror.replayStopValue == "3 steps")
        mirror.levelNumber = 7
        #expect(mirror.replayValue == "level 7")
    }
}
#endif
