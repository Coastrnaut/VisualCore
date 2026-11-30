// StarlightSurveyorsAccessibilityTests — feature 546 (R02-G25-06) T-R02G2506-005 (agent D) (FR-R02G2506-001 … 009;
// SC-R02G2506-001 … 005; clarifications Q1–Q5). On the simulator, through the one app's session host, ported from
// Crystal Quarry's feature-536 tests. Recorded feedback: the presenter's route is an `ExperienceFeedback` with a
// `RecordingHapticSink`, a `RecordingAnnouncementSink`, a clock moved by hand (1 s before every action, beyond the
// haptic planner's 0.05 s and the announcement planner's 0.5 s) and VoiceOver reported running; the presenter's
// `feedbackClock` reads the same clock, so `StarlightSurveyorsFeedbackPlan.speaks(_:at:lastOutcomeAt:)` decides on it.
// The presenter's own `feedbackLog` (`StarlightSurveyorsFeedbackEntry`) holds every routed plan. Every expected entry
// is built from `StarlightSurveyorsFeedbackPlan` (`after(old:new:)`, `refused(code:)`, `refusalText(code:)`,
// `summaryText(core:)`, `gimbalValue(_:play:)`, `zoomValue(_:)`) on the cores captured before and after each step; the
// tests describe the current core after every action, so the presenter's latest core is the current one, and describing
// it again routes nothing.
// Labels and values: SwiftUI's accessibility tree is not inspectable from a unit test, so the panel's source is read
// (`#filePath`): every control's modifier run up to its identifier carries a label and a value; each turnable gimbal
// and the zoom are adjustable and read the mirror's words; Sound is a Button reading "on" or "off"; the summary element
// reads the mirror's summary; no segmented picker. Level 1 (seed 0) is won through the panel's operations alone,
// following its certified plan (the adjustable gimbals send `gimbal.turn [axis, ±1]`, the adjustable zoom `zoom.step
// [±1]`, then Lock and Commit): every step routes exactly `after(old:new:)` as a `state` with a `selection` haptic and
// the progress tail, the commit the win outcome with a `success` haptic and 3 stars. On level 57 (the feature seed
// 2_556) in practice mode (24 actions) the adjustable gimbal y is turned to its limit of ±85° and the adjustable zoom
// to both ends of the level's list: every step is announced, the step past an end is refused in the plan's sentence
// with an error haptic, and with the sound on each accepted step plays one audition and a refusal none; on level 1 a
// turnable x or z gimbal is turned until no action is left and the next turn is refused with the budget sentence; a
// seeded walk of 25 adjustable and button operations from seed 2_556 records exactly the plans. A scripted sequence
// (refusals of every reachable kind, a failed commit, a refusal after it, undo, a redo restoring the failure, undo, the
// next certified step, undo and redo) records exactly the plans, and the panel shows exactly each refusal's sentence.
// An outcome is held for `outcomeHold` (0.5 s): a refusal 0.2 s after a win is logged and felt but not spoken. Frames:
// with Reduce Motion, Reduce Flashing or both, `u_motion` is 0 and the crystallization shows at once after a commit, so
// two stills of one planning state 1.3 s apart and two of the won state after the fade are byte-identical. Sound: the
// state table (wanted × on screen × active) over a `StarlightSurveyorsSound` with recording loops and voices; the
// presenter's sound is off by default and, off, makes no player and plays no audition; on, on screen and active, an
// accepted turn or lock plays the play's `StarlightSurveyorsAudition` once and the commit none. Tiers: the same
// scripted session at level-0, level-1, level-2 and in the fallback gives equal feedback logs, sound decisions (recipes
// and auditions) and eased levels at every step; a memory warning and a tier change mid-fade and mid-crystallization
// reset no eased level, crystal start, feedback log or sound state. Explicit timestamps, synthetic data, explicit
// types, plain loops, no sleep, no wall-clock assertion; each test well under 10 s.
// Feature 547 (R02-G25-07) T-R02G2507-006: the control list gains Replay, Step, Stop replay and the replay position
// (identifiers `replay`, `replay-step`, `replay-stop`, `replay-position`); the Sound button's source now saves the
// choice (`saveSound(on: !mirror.soundOn)`, sending `settings.sound`) and the mirror's choice is the state's
// `soundOn`, applied at the first core taken in; `setSound(on:)`, which these tests drive, stays the presenter's
// presentation-only path.
#if os(iOS)
import CoreGraphics
@testable import StarlightSurveyorsCore
@testable import StarlightSurveyorsExperience
import Foundation
import Testing
import VisualCoreAudioDSP
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreSimulation
import VisualCoreUI

/// A clock the accessibility tests move by hand.
@MainActor
final class StarlightSurveyorsA11yClock {
    /// The current time in seconds.
    var now: Double = 100

    /// Moves the clock forward by `seconds`.
    func advance(_ seconds: Double = 1) { now += seconds }
}

/// A loop player that records what it was asked; `play()` fails when `succeeds` is false.
@MainActor
final class StarlightSurveyorsA11yLoop: StarlightSurveyorsLoopPlaying {
    /// Whether `play()` may play.
    var isEnabled: Bool = false
    /// Whether the loop plays.
    private(set) var isPlaying: Bool = false
    /// Whether `play()` succeeds.
    let succeeds: Bool

    /// A fake loop whose `play()` succeeds when `succeeds` is true.
    init(succeeds: Bool) {
        self.succeeds = succeeds
    }

    /// Starts the loop when enabled and `succeeds`; false otherwise.
    @discardableResult
    func play() -> Bool {
        guard isEnabled, succeeds else { return false }
        isPlaying = true
        return true
    }

    /// Stops the loop.
    func stop() { isPlaying = false }
}

/// An audition voice that records what it was asked to play (no audio).
@MainActor
final class StarlightSurveyorsA11yVoice: StarlightSurveyorsAuditionPlaying {
    /// Every audition played, oldest first.
    private(set) var played: [StarlightSurveyorsAudition] = []
    /// How many times `stop()` was called.
    private(set) var stops: Int = 0

    /// A silent recording voice.
    init() {}

    /// Records `audition`; true when it has partials.
    @discardableResult
    func play(_ audition: StarlightSurveyorsAudition) -> Bool {
        played.append(audition)
        return !audition.partials.isEmpty
    }

    /// Records a stop.
    func stop() { stops += 1 }
}

/// Makes fake loops and voices and keeps them.
@MainActor
final class StarlightSurveyorsA11yFactory {
    /// Whether the loops made from now on succeed in `play()`.
    var succeeds: Bool = true
    /// Every loop made, oldest first.
    private(set) var made: [StarlightSurveyorsA11yLoop] = []
    /// The recipe of every loop made, oldest first.
    private(set) var recipes: [AmbientLoopRecipe] = []
    /// Every voice made, oldest first.
    private(set) var voices: [StarlightSurveyorsA11yVoice] = []

    /// A sound policy starting from `recipe` that makes its players and its voice here.
    func sound(_ recipe: AmbientLoopRecipe) -> StarlightSurveyorsSound {
        let player: (AmbientLoopRecipe) -> any StarlightSurveyorsLoopPlaying = { (next: AmbientLoopRecipe) in
            let loop: StarlightSurveyorsA11yLoop = StarlightSurveyorsA11yLoop(succeeds: self.succeeds)
            self.made.append(loop)
            self.recipes.append(next)
            return loop
        }
        let voice: () -> any StarlightSurveyorsAuditionPlaying = {
            let made: StarlightSurveyorsA11yVoice = StarlightSurveyorsA11yVoice()
            self.voices.append(made)
            return made
        }
        return StarlightSurveyorsSound(recipe: recipe, makePlayer: player, makeVoice: voice)
    }

    /// Every audition played by the voices made here, oldest first.
    var auditions: [StarlightSurveyorsAudition] {
        var all: [StarlightSurveyorsAudition] = []
        for voice in voices { all.append(contentsOf: voice.played) }
        return all
    }
}

/// Helpers of the accessibility tests.
@MainActor
enum StarlightSurveyorsA11y {
    /// The experience's shell.
    typealias Shell = StarlightSurveyorsTest.Shell
    /// The feedback plan.
    typealias Plan = StarlightSurveyorsFeedbackPlan
    /// A feedback log entry.
    typealias Entry = StarlightSurveyorsFeedbackEntry
    /// The adapter.
    typealias Core = StarlightSurveyorsExperienceCore
    /// The presenter.
    typealias Presenter = StarlightSurveyorsPresenter
    /// The mirror.
    typealias Mirror = StarlightSurveyorsMirror
    /// A kernel action.
    typealias Action = StarlightSurveyorsAction

    /// A recording route on a presenter.
    struct Recorder {
        /// The haptics played, in order.
        let haptics: RecordingHapticSink
        /// The announcements posted, in order.
        let announcements: RecordingAnnouncementSink
        /// The clock of the route and of the presenter's feedback clock.
        let clock: StarlightSurveyorsA11yClock
        /// The route itself (for `flush()`).
        let route: ExperienceFeedback
    }

    /// The feature seed (2_546 is taken by Crystal Quarry's tests and `StarlightSurveyorsInvariantTests`): it opens
    /// level 57 (band 3, every gimbal turnable) and seeds the walk.
    nonisolated static let featureSeed: UInt64 = 2_556
    /// The steps of the seeded walk.
    nonisolated static let walkSteps: Int = 25
    /// The practice budget (the kernel's maximum).
    nonisolated static let practiceBudget: Int = 24
    /// The still width of the frame tests (aspect 1.5).
    nonisolated static let stillWidth: Int = 96
    /// The still height of the frame tests.
    nonisolated static let stillHeight: Int = 64
    /// The impossible day of the refusal script (2027 is not a leap year).
    nonisolated static let impossibleDate: [Double] = [2027, 2, 29]
    /// The true minus sign of the angle words.
    nonisolated static let minus: String = "\u{2212}"

    /// The panel's controls by identifier as written in the source (an interpolated name as its source text): each
    /// needs a label and a value (clarification Q2).
    nonisolated static let controlNames: [String] = [
        "sound", "summary", "turn-\\(lower)-minus", "turn-\\(lower)-plus", "gimbal-\\(lower)", "zoom-minus",
        "zoom-plus", "zoom", "lock", "unlock", "commit", "undo", "redo", "next-level", "inspect-next-star",
        "inspect-next-lens", "inspect-checkpoint", "inspect-gimbal-\\(name)", "inspect-none", "reset-view", "hint",
        "dismiss-tutorial", "campaign", "daily", "practice", "level-minus", "level-plus", "play-level", "level-picked",
        "replay", "replay-step", "replay-stop", "replay-position",
    ]
    /// The adjustable elements (increment and decrement) and the value each reads, as written in the source.
    nonisolated static let adjustables: [(name: String, value: String)] = [
        ("gimbal-\\(lower)", "value"), ("zoom", "mirror.zoomValue"),
    ]

    /// The refusal codes of clarification Q1 with their sentences.
    nonisolated static let refusalSentences: [(code: String, text: String)] = [
        ("r02-g25.stage", "The level is over: undo a failed commit or go to the next level."),
        ("r02-g25.action", "That cannot be done here (a fixed gimbal, gimbal y at its limit, no wider or narrower "
            + "zoom, every checkpoint already locked, none locked), or there is nothing to undo or redo."),
        ("r02-g25.budget", "No actions are left: undo a turn or a zoom, or lock, unlock or commit, which spend "
            + "nothing."),
        ("r02-g25.stale", "The play changed before the action arrived."),
        ("r02-g25.level", "The next level could not be made."),
        ("r02-g25.generation", "The next level could not be made."),
        ("r02-g25.locked", "That level is not open yet, or there is no next open level."),
        ("r02-g25.date", "That date does not exist."),
        ("r02-g25.not-whole", "The values must be whole numbers."),
        ("r02-g25.step", "A turn or a zoom needs a step of one up or one down."),
        ("r02-g25.malformed", "That action is not available now."),
        ("action.out-of-range", "That action is not available now."),
    ]

    /// Opens Starlight Surveyors with `seed` (level `seed % 100 + 1`) at a 360 × 240-point view (one frame drawn,
    /// `setUp` issued and drawn) and describes the result so the presenter holds the latest core.
    static func open(_ session: ExperienceSession, seed: UInt64 = 0, setUp: [Action] = [],
                     reduceMotion: Bool = false, reduceFlashing: Bool = false,
                     configure: ((Presenter) -> Void)? = nil) async throws -> Shell {
        let shell: Shell = try await StarlightSurveyorsTest.open(session, seed: seed, setUp: setUp,
                                                                 reduceMotion: reduceMotion,
                                                                 reduceFlashing: reduceFlashing,
                                                                 size: CGSize(width: 360, height: 240),
                                                                 configure: configure)
        try describe(shell)
        return shell
    }

    /// Injects a recording route (VoiceOver running, the test's clock) and the same clock as the feedback clock.
    static func record(_ presenter: Presenter) -> Recorder {
        let haptics: RecordingHapticSink = RecordingHapticSink()
        let announcements: RecordingAnnouncementSink = RecordingAnnouncementSink()
        let clock: StarlightSurveyorsA11yClock = StarlightSurveyorsA11yClock()
        let route: ExperienceFeedback = ExperienceFeedback(hapticSink: haptics, announcementSink: announcements,
                                                           clock: { clock.now }, voiceOverRunning: { true })
        presenter.feedback = route
        presenter.feedbackClock = { clock.now }
        return Recorder(haptics: haptics, announcements: announcements, clock: clock, route: route)
    }

    /// Injects a route into throwaway sinks with VoiceOver off (no system haptic or announcement).
    static func quiet(_ presenter: Presenter) {
        presenter.feedback = ExperienceFeedback(hapticSink: RecordingHapticSink(),
                                                announcementSink: RecordingAnnouncementSink(),
                                                voiceOverRunning: { false })
    }

    /// Replaces the presenter's sound with one over `factory`'s recording players and turns it on, on screen and
    /// active (no audio session is touched).
    static func soundOn(_ presenter: Presenter, _ factory: StarlightSurveyorsA11yFactory) {
        presenter.sound = factory.sound(AmbientLoopRecipe.gentle)
        presenter.setSound(on: true)
        presenter.controlsAppeared()
        presenter.sceneActive(true)
    }

    /// The current core of `shell`.
    static func core(_ shell: Shell) throws -> Core {
        try StarlightSurveyorsTest.core(shell)
    }

    /// Describes the current core of `shell` (the presenter takes it in once).
    static func describe(_ shell: Shell) throws {
        let current: Core = try core(shell)
        _ = shell.presenter.describe(current)
    }

    /// The texts of `plans` that are announced, in order.
    static func texts(_ plans: [Plan]) -> [String] {
        var result: [String] = []
        for plan in plans {
            if let text = plan.text, plan.kind != nil { result.append(text) }
        }
        return result
    }

    /// The haptics of `plans`, in order.
    static func haptics(_ plans: [Plan]) -> [HapticKind] {
        var result: [HapticKind] = []
        for plan in plans {
            if let haptic = plan.haptic { result.append(haptic) }
        }
        return result
    }

    /// The log entries of `plans`, in order.
    static func entries(_ plans: [Plan]) -> [Entry] {
        var result: [Entry] = []
        for plan in plans { result.append(Entry(plan)) }
        return result
    }

    // MARK: The panel's operations

    /// Carries out the kernel `action` with the panel's operations: a turn by the gimbal's adjustable element, a zoom
    /// by the zoom's adjustable element, Lock, Unlock and Commit by their buttons (all through the presenter).
    @discardableResult
    static func operate(_ shell: Shell, _ action: Action) -> ActionResult {
        let presenter: Presenter = shell.presenter
        switch action {
        case let .turn(axis, step):
            return presenter.adjustGimbal(axis, step: step.rawValue, port: shell.port)
        case let .zoom(step):
            return presenter.adjustZoom(step: step.rawValue, port: shell.port)
        case .lock:
            return presenter.send("checkpoint.lock", [], port: shell.port)
        case .unlock:
            return presenter.send("checkpoint.unlock", [], port: shell.port)
        case .commit:
            return presenter.send("alignment.commit", [], port: shell.port)
        }
    }

    // MARK: Sending

    /// Carries out the accepted `operation` one clock second later, describes the new core and expects exactly one
    /// routed entry equal to `after(old:new:)`, posted to the sinks; describing again routes nothing; the panel's
    /// message is cleared and the summary follows. Returns the plan.
    @discardableResult
    static func accepted(_ shell: Shell, _ recorder: Recorder, _ what: String,
                         sourceLocation: SourceLocation = #_sourceLocation,
                         _ operation: () -> ActionResult) throws -> Plan {
        let presenter: Presenter = shell.presenter
        let old: Core = try core(shell)
        let logBefore: Int = presenter.feedbackLog.count
        recorder.clock.advance()
        let result: ActionResult = operation()
        #expect(result == .accepted, "\(what): \(result.code)", sourceLocation: sourceLocation)
        let new: Core = try core(shell)
        _ = presenter.describe(new)
        let plan: Plan = Plan.after(old: old, new: new)
        #expect(plan.text != nil, "\(what) is announced", sourceLocation: sourceLocation)
        #expect(presenter.feedbackLog.count == logBefore + 1, "\(what) routes one plan",
                sourceLocation: sourceLocation)
        #expect(presenter.feedbackLog.last == Entry(plan), sourceLocation: sourceLocation)
        #expect(recorder.announcements.announced.last == plan.text, sourceLocation: sourceLocation)
        if let haptic = plan.haptic {
            #expect(recorder.haptics.played.last == haptic, sourceLocation: sourceLocation)
        }
        let routed: Int = presenter.feedbackLog.count
        _ = presenter.describe(new)
        #expect(presenter.feedbackLog.count == routed, "describing the same state again routes nothing",
                sourceLocation: sourceLocation)
        #expect(presenter.mirror.message == nil, "an accepted action clears the message",
                sourceLocation: sourceLocation)
        #expect(presenter.mirror.summary == Plan.summaryText(core: new), sourceLocation: sourceLocation)
        return plan
    }

    /// ``accepted(_:_:_:sourceLocation:_:)`` for `control` with `values` sent through the presenter.
    @discardableResult
    static func sendAccepted(_ shell: Shell, _ recorder: Recorder, _ control: String, _ values: [Double],
                             sourceLocation: SourceLocation = #_sourceLocation) throws -> Plan {
        let presenter: Presenter = shell.presenter
        let port: ExperienceActionPort = shell.port
        return try accepted(shell, recorder, "\(control) \(values)", sourceLocation: sourceLocation) {
            presenter.send(control, values, port: port)
        }
    }

    /// Carries out the refused `operation` one clock second later; expects a refusal, an unchanged digest, the refusal
    /// plan routed (kind `rejection`, haptic `error`), exactly its sentence in the panel and the bare code in
    /// `refusalLog`. Returns the plan and the bare code.
    @discardableResult
    static func refused(_ shell: Shell, _ recorder: Recorder, _ what: String,
                        sourceLocation: SourceLocation = #_sourceLocation,
                        _ operation: () -> ActionResult) throws -> (plan: Plan, code: String) {
        let presenter: Presenter = shell.presenter
        let digest: String = try StarlightSurveyorsTest.digest(shell)
        let logBefore: Int = presenter.feedbackLog.count
        let playedBefore: Int = recorder.haptics.played.count
        recorder.clock.advance()
        let result: ActionResult = operation()
        #expect(!result.isAccepted, "\(what) is refused", sourceLocation: sourceLocation)
        let plan: Plan = Plan.refused(code: result.code)
        #expect(plan.kind == .rejection, sourceLocation: sourceLocation)
        #expect(plan.haptic == .error, sourceLocation: sourceLocation)
        #expect(plan.text == Plan.refusalText(code: result.code), sourceLocation: sourceLocation)
        #expect(presenter.feedbackLog.count == logBefore + 1, "a refusal routes one plan",
                sourceLocation: sourceLocation)
        #expect(presenter.feedbackLog.last == Entry(plan), sourceLocation: sourceLocation)
        #expect(presenter.mirror.message == plan.text, "the panel shows exactly the plan's sentence",
                sourceLocation: sourceLocation)
        let bare: String = Mirror.bareCode(result.code)
        #expect(presenter.refusalLog.last?.code == bare, sourceLocation: sourceLocation)
        #expect(recorder.haptics.played.count == playedBefore + 1, sourceLocation: sourceLocation)
        #expect(recorder.haptics.played.last == .error, "a refusal plays an error haptic",
                sourceLocation: sourceLocation)
        #expect(recorder.announcements.announced.last == plan.text, sourceLocation: sourceLocation)
        #expect(try StarlightSurveyorsTest.digest(shell) == digest, "a refusal changes nothing",
                sourceLocation: sourceLocation)
        let count: Int = presenter.feedbackLog.count
        try describe(shell)
        #expect(presenter.feedbackLog.count == count, "describing after a refusal routes nothing",
                sourceLocation: sourceLocation)
        return (plan, bare)
    }

    /// ``refused(_:_:_:sourceLocation:_:)`` for `control` with `values` sent through the presenter.
    @discardableResult
    static func sendRefused(_ shell: Shell, _ recorder: Recorder, _ control: String, _ values: [Double],
                            sourceLocation: SourceLocation = #_sourceLocation) throws -> (plan: Plan, code: String) {
        let presenter: Presenter = shell.presenter
        let port: ExperienceActionPort = shell.port
        return try refused(shell, recorder, "\(control) \(values)", sourceLocation: sourceLocation) {
            presenter.send(control, values, port: port)
        }
    }

    /// The scripted session of the tier test, through the presenter, an off-screen still drawn after each step at a
    /// fixed frame time (1 s apart, so every fade completes) and the core described: a refused undo, the certified plan
    /// of level 1, undo and redo; then the commit with two stills 0.05 s apart (mid-fade and mid-crystallization).
    /// Returns the eased levels after every step and the last frame time.
    static func scriptedSession(_ session: ExperienceSession,
                                _ shell: Shell) throws -> (lights: [StarlightSurveyorsLights], time: Double) {
        let presenter: Presenter = shell.presenter
        var sends: [(control: String, values: [Double])] = [("play.undo", [])]
        for action in try StarlightSurveyorsTest.certifiedPlan(1) {
            sends.append(StarlightSurveyorsTest.control(action))
        }
        sends.append(("play.undo", []))
        sends.append(("play.redo", []))
        var lights: [StarlightSurveyorsLights] = []
        var time: Double = 10
        for send in sends {
            _ = presenter.send(send.control, send.values, port: shell.port)
            time += 1
            _ = try StarlightSurveyorsTest.still(session, width: stillWidth, height: stillHeight, time: time)
            try describe(shell)
            lights.append(presenter.lights)
        }
        _ = presenter.send("alignment.commit", [], port: shell.port)
        for _ in 0..<2 {
            time += 0.05
            _ = try StarlightSurveyorsTest.still(session, width: stillWidth, height: stillHeight, time: time)
            try describe(shell)
            lights.append(presenter.lights)
        }
        return (lights, time)
    }

    // MARK: The panel's source

    /// The panel's source text (`Experience/StarlightSurveyorsControls.swift`, beside this test's folder).
    static func panelSource() throws -> String {
        let tests: URL = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        let file: URL = tests.deletingLastPathComponent().appendingPathComponent("Experience")
            .appendingPathComponent("StarlightSurveyorsControls.swift")
        return try String(contentsOf: file, encoding: .utf8)
    }

    /// The modifier run of the control with identifier `name` in `source`: the text after the previous
    /// `.accessibilityIdentifier(` (or the start) up to `.accessibilityIdentifier(port.identifier("<name>"))`; nil
    /// when the identifier is missing.
    static func modifierRun(_ name: String, in source: String) -> Substring? {
        let marker: String = ".accessibilityIdentifier(port.identifier(\"" + name + "\"))"
        guard let end = source.range(of: marker) else { return nil }
        let before: Substring = source[source.startIndex..<end.lowerBound]
        let start: String.Index = before.range(of: ".accessibilityIdentifier(", options: .backwards)?.upperBound
            ?? source.startIndex
        return source[start..<end.lowerBound]
    }
}

/// The accessibility, comfort, sound and tier tests of Starlight Surveyors' presenter, scene and panel.
@MainActor
@Suite(.serialized) struct StarlightSurveyorsAccessibilityTests {
    /// The helpers.
    typealias Access = StarlightSurveyorsA11y
    /// The feedback plan.
    typealias Plan = StarlightSurveyorsFeedbackPlan
    /// A feedback log entry.
    typealias Entry = StarlightSurveyorsFeedbackEntry
    /// The presenter.
    typealias Presenter = StarlightSurveyorsPresenter
    /// The adapter.
    typealias Core = StarlightSurveyorsExperienceCore
    /// The mirror.
    typealias Mirror = StarlightSurveyorsMirror
    /// A kernel action.
    typealias Action = StarlightSurveyorsAction

    // MARK: Labels, values and the summary element (FR-R02G2506-001; SC-R02G2506-001; clarification Q2)

    /// The panel's source gives every control a label and a value before its identifier; each turnable gimbal and the
    /// zoom are adjustable and read the mirror's words; Sound is a Button reading "on" or "off"; the summary element
    /// reads the mirror's summary; the panel keeps a 520-point readable width and has no segmented picker or toggle.
    @Test func everyControlCarriesALabelAndAValueInTheSource() throws {
        let source: String = try Access.panelSource()
        for name in Access.controlNames {
            let run: Substring? = Access.modifierRun(name, in: source)
            #expect(run != nil, "\(name) has an identifier")
            guard let run else { continue }
            #expect(run.contains(".accessibilityLabel("), "\(name) has a label")
            #expect(run.contains(".accessibilityValue("), "\(name) has a value")
        }
        for entry in Access.adjustables {
            let run: Substring? = Access.modifierRun(entry.name, in: source)
            #expect(run?.contains(".accessibilityAdjustableAction") == true, "\(entry.name) is adjustable")
            #expect(run?.contains(".accessibilityValue(" + entry.value + ")") == true, "\(entry.name) reads its words")
        }
        #expect(!source.contains(".pickerStyle(.segmented)"), "never a segmented picker")
        #expect(!source.contains("Toggle("), "the Sound choice is a Button")
        let sound: Substring? = Access.modifierRun("sound", in: source)
        #expect(sound?.contains("mirror.soundOn ? \"on\" : \"off\"") == true, "Sound reads on or off")
        // Since feature 547 (R02-G25-07) T-R02G2507-006 the button saves the choice through `settings.sound`.
        #expect(sound?.contains("saveSound(on: !mirror.soundOn)") == true, "the button saves the sound choice")
        let summary: Substring? = Access.modifierRun("summary", in: source)
        #expect(summary?.contains(".accessibilityValue(mirror.summary)") == true, "the summary reads the plan's words")
        #expect(summary?.contains(".accessibilityLabel(\"Observatory\")") == true, "the summary is the Observatory")
        #expect(StarlightSurveyorsControls.readableWidth == 520)
        let names: [String] = StarlightSurveyorsControls.identifierNames
        #expect(Set(names).count == names.count, "every identifier name is listed once")
        for name in ["gimbal-x", "gimbal-y", "gimbal-z", "zoom", "summary", "sound", "replay", "replay-step",
                     "replay-stop", "replay-position"] {
            #expect(names.contains(name), "\(name) is listed")
        }
    }

    /// After level 1 is described the gimbal, zoom, Lock, Unlock, Commit, Undo, Redo and Next level values and the
    /// summary read the words of clarification Q2; describing the opening routes nothing; the sound is off; every
    /// refusal code reads the plan's sentence, with or without the engine's prefix, and the mirror forwards to it
    /// whatever the control.
    @Test func valuesAndRefusalSentencesAreInWords() throws {
        let presenter: Presenter = Presenter(reduceMotion: false, reduceFlashing: false)
        Access.quiet(presenter)
        let core: Core = try Core.opening(number: 1)
        _ = presenter.describe(core)
        let mirror: Mirror = presenter.mirror
        let play: StarlightSurveyorsPlay = core.play
        for axis in play.level.turnable {
            let value: String = mirror.gimbalValue(axis.rawValue)
            #expect(value == Plan.gimbalValue(axis, play: play), "\(axis.words): \(value)")
            #expect(value.hasSuffix("°"), "\(value)")
        }
        #expect(mirror.zoomValue == Plan.zoomValue(play), "\(mirror.zoomValue)")
        #expect(mirror.zoomValue.contains("×, setting "), "\(mirror.zoomValue)")
        #expect(mirror.zoomValue.hasSuffix(" of \(play.level.zooms.count)"), "\(mirror.zoomValue)")
        #expect(mirror.lockValue == Plan.lockValue(play), "\(mirror.lockValue)")
        #expect(mirror.lockValue.hasPrefix("0 of \(play.level.checkpoints.count) checkpoints locked, checkpoint 1 "))
        #expect(mirror.unlockValue == "0 of \(play.level.checkpoints.count) checkpoints locked")
        #expect(mirror.commitValue == Plan.commitValue(play), "\(mirror.commitValue)")
        #expect(mirror.commitValue.hasPrefix("would fail: "), "the opening would not win: \(mirror.commitValue)")
        #expect(mirror.undoValue == "not available")
        #expect(mirror.redoValue == "not available")
        #expect(mirror.nextLevelValue == "no further level open")
        let summary: String = Plan.summaryText(core: core)
        #expect(mirror.summary == summary, "\(mirror.summary)")
        #expect(presenter.summaryText == summary)
        #expect(mirror.summary.hasSuffix(" Level 1, band 1."), "\(mirror.summary)")
        #expect(presenter.feedbackLog.isEmpty, "describing the opening plans nothing")
        #expect(!core.soundOn, "the saved sound choice is off by default (feature 547)")
        #expect(!mirror.soundOn, "the Sound choice reads the state's choice: off by default")
        #expect(!presenter.sound.wanted)
        for entry in Access.refusalSentences {
            let plan: Plan = Plan.refused(code: entry.code)
            #expect(plan.text == entry.text, "\(entry.code): \(plan.text ?? "nil")")
            #expect(plan.kind == .rejection)
            #expect(plan.haptic == .error)
            #expect(Plan.refusalText(code: Plan.rulePrefix + entry.code) == entry.text, "\(entry.code) prefixed")
            #expect(Mirror.refusalText(code: entry.code) == entry.text, "the mirror forwards \(entry.code)")
            #expect(Mirror.refusalMessage(code: entry.code, control: "level.next") == entry.text)
            #expect(Mirror.refusalMessage(code: Plan.rulePrefix + entry.code, control: "level.select") == entry.text)
        }
    }

    // MARK: The panel's operations alone (SC-R02G2506-001; clarifications Q1, Q2)

    /// Level 1 (seed 0) is won with the panel's operations alone, following its certified plan: every turn by the
    /// adjustable gimbal, zoom by the adjustable zoom and lock by Lock routes exactly `after(old:new:)` as a `state`
    /// with a `selection` haptic and the progress tail; the commit routes the win outcome with a `success` haptic and
    /// 3 stars; the sinks hold the plans' words and haptics in order; the sound off plays nothing.
    @Test func levelOneWonWithThePanelOperations() async throws {
        let session: ExperienceSession = ExperienceSession()
        defer { session.close() }
        let shell: Access.Shell = try await Access.open(session, seed: 0)
        let presenter: Presenter = shell.presenter
        let recorder: Access.Recorder = Access.record(presenter)
        let logBase: Int = presenter.feedbackLog.count
        let plan: [Action] = try StarlightSurveyorsTest.certifiedPlan(1)
        try #require(!plan.isEmpty, "level 1 has a certified plan")
        let budget: Int = try Access.core(shell).play.level.budget
        var expected: [Plan] = []
        for action in plan {
            let step: Plan = try Access.accepted(shell, recorder, "\(action)") { Access.operate(shell, action) }
            #expect(step.kind == .state, "\(action)")
            #expect(step.haptic == .selection, "\(action)")
            #expect(step.text?.hasSuffix(" left.") == true, "\(step.text ?? "nil")")
            #expect(step.text?.contains(", committing now would ") == true, "\(step.text ?? "nil")")
            expected.append(step)
        }
        let before: Core = try Access.core(shell)
        try #require(before.play.stage == .playing, "\(before.play.stage)")
        #expect(before.play.report.wins, "committing now would win")
        #expect(before.play.actionsLeft >= 0 && before.play.actionsSpent <= budget, "within the budget")
        #expect(presenter.mirror.commitValue == "would win")
        let commit: Plan = try Access.sendAccepted(shell, recorder, "alignment.commit", [])
        expected.append(commit)
        let won: Core = try Access.core(shell)
        #expect(won.play.stage == .won, "\(won.play.stage)")
        let log: [Entry] = Array(presenter.feedbackLog.dropFirst(logBase))
        #expect(log == Access.entries(expected))
        #expect(commit.kind == .outcome)
        #expect(commit.haptic == .success)
        #expect(commit.trigger == "alignment.commit")
        let winText: String = commit.text ?? ""
        #expect(winText.hasPrefix(Plan.wonText + " Level won spending "), "\(winText)")
        #expect(winText.hasSuffix(", 3 of 3 stars."), "the certified plan earns 3 stars: \(winText)")
        #expect(recorder.announcements.announced == Access.texts(expected), "\(recorder.announcements.announced)")
        #expect(recorder.haptics.played == Access.haptics(expected), "\(recorder.haptics.played)")
        #expect(presenter.mirror.message == nil)
        #expect(presenter.sound.auditionsPlayed == 0, "the sound off plays no audition")
    }

    /// Level 57 (the feature seed 2_556) in practice mode: the adjustable gimbal y turns to its limit, every step
    /// announced with the new angle, and the step past ±85° is refused in the plan's sentence; the adjustable zoom
    /// reaches both ends of the level's list ("setting n of n", "setting 1 of n") and the step past each end is
    /// refused; with the sound on each accepted step plays the play's audition once and a refusal none.
    @Test func adjustablesReachTheirEndsAndRefuseBeyond() async throws {
        let session: ExperienceSession = ExperienceSession()
        defer { session.close() }
        let shell: Access.Shell = try await Access.open(session, seed: Access.featureSeed)
        let presenter: Presenter = shell.presenter
        let mirror: Mirror = presenter.mirror
        let recorder: Access.Recorder = Access.record(presenter)
        let practice: Plan = try Access.accepted(shell, recorder, "Practice") {
            presenter.playPractice(port: shell.port)
        }
        #expect(practice.kind == .level, "a mode change plans a level announcement")
        let opening: Core = try Access.core(shell)
        #expect(opening.levelNumber == StarlightSurveyorsExperienceCore.levelNumber(forSeed: Access.featureSeed))
        #expect(opening.play.level.budget == Access.practiceBudget, "\(opening.play.level.budget)")
        try #require(opening.play.level.turnable.contains(.y), "gimbal y turns on level \(opening.levelNumber)")
        let factory: StarlightSurveyorsA11yFactory = StarlightSurveyorsA11yFactory()
        Access.soundOn(presenter, factory)
        let limit: Int = StarlightSurveyorsPose.tilts.upperBound
        let y0: Int = opening.play.pose.y
        let direction: Int = y0 >= 0 ? 1 : -1
        let turns: Int = limit - abs(y0)
        let zooms: Int = opening.play.level.zooms.count
        try #require(turns + 2 * zooms <= opening.play.actionsLeft, "the walk fits the practice budget")
        var accepted: Int = 0

        for _ in 0..<turns {
            let step: Plan = try Access.accepted(shell, recorder, "gimbal y \(direction)") {
                presenter.adjustGimbal(.y, step: direction, port: shell.port)
            }
            let value: String = mirror.gimbalValue(StarlightSurveyorsAxis.y.rawValue)
            #expect(step.text?.hasPrefix("Gimbal y turned to " + value + ". ") == true, "\(step.text ?? "nil")")
            accepted += 1
        }
        let atLimit: Core = try Access.core(shell)
        #expect(atLimit.play.pose.y == direction * limit, "\(atLimit.play.pose.y)")
        let limitWords: String = direction > 0 ? "85°" : Access.minus + "85°"
        #expect(mirror.gimbalValue(StarlightSurveyorsAxis.y.rawValue) == limitWords)
        let beyond: (plan: Plan, code: String) = try Access.refused(shell, recorder, "gimbal y past its limit") {
            presenter.adjustGimbal(.y, step: direction, port: shell.port)
        }
        #expect(beyond.code == "r02-g25.action", "\(beyond.code)")
        #expect(presenter.sound.auditionsPlayed == accepted, "a refusal plays no audition")

        for _ in 0..<zooms {
            let play: StarlightSurveyorsPlay = try Access.core(shell).play
            if play.pose.zoom == play.level.zooms[zooms - 1] { break }
            let step: Plan = try Access.accepted(shell, recorder, "zoom in") {
                presenter.adjustZoom(step: 1, port: shell.port)
            }
            #expect(step.text?.hasPrefix("Zoomed in to " + mirror.zoomValue + ". ") == true, "\(step.text ?? "nil")")
            accepted += 1
        }
        #expect(mirror.zoomValue.hasSuffix("setting \(zooms) of \(zooms)"), "\(mirror.zoomValue)")
        let widest: (plan: Plan, code: String) = try Access.refused(shell, recorder, "zoom past the last setting") {
            presenter.adjustZoom(step: 1, port: shell.port)
        }
        #expect(widest.code == "r02-g25.action", "\(widest.code)")
        for _ in 0..<zooms {
            let play: StarlightSurveyorsPlay = try Access.core(shell).play
            if play.pose.zoom == play.level.zooms[0] { break }
            let step: Plan = try Access.accepted(shell, recorder, "zoom out") {
                presenter.adjustZoom(step: -1, port: shell.port)
            }
            #expect(step.text?.hasPrefix("Zoomed out to " + mirror.zoomValue + ". ") == true, "\(step.text ?? "nil")")
            accepted += 1
        }
        #expect(mirror.zoomValue.hasSuffix("setting 1 of \(zooms)"), "\(mirror.zoomValue)")
        let narrowest: (plan: Plan, code: String) = try Access.refused(shell, recorder, "zoom past the first") {
            presenter.adjustZoom(step: -1, port: shell.port)
        }
        #expect(narrowest.code == "r02-g25.action", "\(narrowest.code)")
        #expect(presenter.sound.auditionsPlayed == accepted, "one audition per accepted step, none per refusal")
        let current: StarlightSurveyorsPlay = try Access.core(shell).play
        #expect(factory.auditions.last == StarlightSurveyorsAudition.of(play: current), "the play's audition")
        presenter.controlsDisappeared()
        #expect(factory.made.last?.isPlaying == false, "leaving the screen stops the loop")
    }

    /// Level 1: a turnable x or z gimbal (which wraps, never at a limit) is turned by its adjustable element until no
    /// action is left, every turn announced; the next turn is refused with the budget sentence.
    @Test func noActionLeftIsRefusedInWords() async throws {
        let session: ExperienceSession = ExperienceSession()
        defer { session.close() }
        let shell: Access.Shell = try await Access.open(session, seed: 0)
        let presenter: Presenter = shell.presenter
        let recorder: Access.Recorder = Access.record(presenter)
        let opening: Core = try Access.core(shell)
        var wrapping: StarlightSurveyorsAxis?
        for axis in opening.play.level.turnable where axis != .y && wrapping == nil { wrapping = axis }
        let axis: StarlightSurveyorsAxis = try #require(wrapping, "level 1 turns gimbal x or z")
        var step: Int = 1
        for _ in 0..<opening.play.level.budget {
            if try Access.core(shell).play.actionsLeft == 0 { break }
            let turn: Int = step
            try Access.accepted(shell, recorder, "\(axis.words) \(turn)") {
                presenter.adjustGimbal(axis, step: turn, port: shell.port)
            }
            step = -step
        }
        #expect(try Access.core(shell).play.actionsLeft == 0, "every action spent")
        let none: (plan: Plan, code: String) = try Access.refused(shell, recorder, "a turn with no action left") {
            presenter.adjustGimbal(axis, step: 1, port: shell.port)
        }
        #expect(none.code == "r02-g25.budget", "\(none.code)")
        #expect(none.plan.text == "No actions are left: undo a turn or a zoom, or lock, unlock or commit, which spend "
            + "nothing.")
    }

    /// A walk of 25 operations on level 57 chosen from the feature seed 2_556 (each turnable gimbal's adjustable
    /// element up or down, the zoom's up or down, Lock, Unlock, Undo, Redo): each accepted step routes exactly
    /// `after(old:new:)` and each refusal `refused(code:)`; the log, the announcements and the haptics equal the plans.
    @Test func aSeededWalkAnnouncesExactlyThePlans() async throws {
        let session: ExperienceSession = ExperienceSession()
        defer { session.close() }
        let shell: Access.Shell = try await Access.open(session, seed: Access.featureSeed)
        let presenter: Presenter = shell.presenter
        let recorder: Access.Recorder = Access.record(presenter)
        let logBase: Int = presenter.feedbackLog.count
        let turnable: [StarlightSurveyorsAxis] = try Access.core(shell).play.level.turnable
        var random: SeededRandom = SeededRandom(seed: Access.featureSeed)
        var expected: [Plan] = []
        let choices: Int = 2 * turnable.count + 6
        for index in 0..<Access.walkSteps {
            let pick: Int = Int(random.next() % UInt64(choices))
            let old: Core = try Access.core(shell)
            recorder.clock.advance()
            let result: ActionResult
            if pick < 2 * turnable.count {
                result = presenter.adjustGimbal(turnable[pick / 2], step: pick % 2 == 0 ? 1 : -1, port: shell.port)
            } else {
                switch pick - 2 * turnable.count {
                case 0: result = presenter.adjustZoom(step: 1, port: shell.port)
                case 1: result = presenter.adjustZoom(step: -1, port: shell.port)
                case 2: result = presenter.send("checkpoint.lock", [], port: shell.port)
                case 3: result = presenter.send("checkpoint.unlock", [], port: shell.port)
                case 4: result = presenter.send("play.undo", [], port: shell.port)
                default: result = presenter.send("play.redo", [], port: shell.port)
                }
            }
            let new: Core = try Access.core(shell)
            _ = presenter.describe(new)
            let plan: Plan = result.isAccepted ? Plan.after(old: old, new: new) : Plan.refused(code: result.code)
            #expect(presenter.feedbackLog.last == Entry(plan), "step \(index) pick \(pick)")
            if !result.isAccepted {
                #expect(presenter.mirror.message == plan.text, "step \(index): the refusal's sentence")
            }
            if plan != Plan.none { expected.append(plan) }
        }
        let log: [Entry] = Array(presenter.feedbackLog.dropFirst(logBase))
        #expect(log == Access.entries(expected))
        #expect(recorder.announcements.announced == Access.texts(expected), "\(recorder.announcements.announced)")
        #expect(recorder.haptics.played == Access.haptics(expected), "\(recorder.haptics.played)")
    }

    // MARK: A scripted sequence (SC-R02G2506-002; clarification Q1)

    /// On level 1: refusals — undo and unlock with nothing to take back, a value that is not whole, a zoom step of 0,
    /// a level not open yet and an impossible date — each read in the plan's sentence with an error haptic; the
    /// failing commit (outcome, warning); a commit after it ("The level is over: …"); undo (state); a redo restoring
    /// the failure (outcome); undo; the next certified step (state), undo and redo: the log, the announcements and the
    /// haptics equal the plans exactly.
    @Test func scriptedSequenceAnnouncesExactlyThePlans() async throws {
        let setUp: [Action] = try #require(try StarlightSurveyorsTeaching.failingSetUp(),
                                           "level 1 has a failing commit")
        let certified: [Action] = try StarlightSurveyorsTest.certifiedPlan(1)
        let session: ExperienceSession = ExperienceSession()
        defer { session.close() }
        let shell: Access.Shell = try await Access.open(session, seed: 0)
        let presenter: Presenter = shell.presenter
        let recorder: Access.Recorder = Access.record(presenter)
        let opening: Core = try Access.core(shell)
        let logBase: Int = presenter.feedbackLog.count
        var expected: [Plan] = []

        // Refusals, each in the plan's sentence.
        let undo: (plan: Plan, code: String) = try Access.sendRefused(shell, recorder, "play.undo", [])
        #expect(undo.code == "r02-g25.action", "\(undo.code)")
        expected.append(undo.plan)
        let unlock: (plan: Plan, code: String) = try Access.sendRefused(shell, recorder, "checkpoint.unlock", [])
        #expect(unlock.code == "r02-g25.action", "\(unlock.code)")
        expected.append(unlock.plan)
        let whole: (plan: Plan, code: String) = try Access.sendRefused(shell, recorder, "gimbal.turn", [0, 0.5])
        #expect(whole.code == "r02-g25.not-whole", "\(whole.code)")
        #expect(whole.plan.text == "The values must be whole numbers.")
        expected.append(whole.plan)
        let zero: (plan: Plan, code: String) = try Access.sendRefused(shell, recorder, "zoom.step", [0])
        #expect(zero.code == "r02-g25.step", "\(zero.code)")
        #expect(zero.plan.text == "A turn or a zoom needs a step of one up or one down.")
        expected.append(zero.plan)
        if opening.progress.frontier == 1 {
            let locked: (plan: Plan, code: String) = try Access.sendRefused(shell, recorder, "level.select", [2])
            #expect(locked.code == "r02-g25.locked", "\(locked.code)")
            #expect(locked.plan.text == "That level is not open yet, or there is no next open level.")
            expected.append(locked.plan)
        }
        let date: (plan: Plan, code: String) = try Access.sendRefused(shell, recorder, "mode.daily",
                                                                      Access.impossibleDate)
        #expect(date.code == "r02-g25.date", "\(date.code)")
        #expect(date.plan.text == "That date does not exist.")
        expected.append(date.plan)

        // The failing set-up, then the commit.
        for action in setUp {
            expected.append(try Access.accepted(shell, recorder, "\(action)") { Access.operate(shell, action) })
        }
        let failed: Plan = try Access.sendAccepted(shell, recorder, "alignment.commit", [])
        try #require(try Access.core(shell).play.stage == .failed, "the commit fails")
        #expect(failed.kind == .outcome)
        #expect(failed.haptic == .warning)
        expected.append(failed)
        let ended: (plan: Plan, code: String) = try Access.sendRefused(shell, recorder, "alignment.commit", [])
        #expect(ended.code == "r02-g25.stage", "\(ended.code)")
        #expect(ended.plan.text == "The level is over: undo a failed commit or go to the next level.")
        expected.append(ended.plan)
        let undone: Plan = try Access.sendAccepted(shell, recorder, "play.undo", [])
        #expect(undone.kind == .state, "an undo out of a failed play is a state")
        #expect(undone.haptic == .selection)
        #expect(undone.text?.hasPrefix("Undone. ") == true, "\(undone.text ?? "nil")")
        expected.append(undone)
        let restored: Plan = try Access.sendAccepted(shell, recorder, "play.redo", [])
        #expect(try Access.core(shell).play.stage == .failed, "the redo restores the failed commit")
        #expect(restored.kind == .outcome, "a redo that commits again plans only the outcome")
        #expect(restored.haptic == .warning)
        expected.append(restored)
        expected.append(try Access.sendAccepted(shell, recorder, "play.undo", []))

        // The next certified step, undo and redo.
        try #require(setUp.count < certified.count, "a certified step follows the failing set-up")
        let next: Action = certified[setUp.count]
        let made: Plan = try Access.accepted(shell, recorder, "\(next)") { Access.operate(shell, next) }
        #expect(made.kind == .state)
        #expect(made.haptic == .selection)
        expected.append(made)
        let undoMade: Plan = try Access.sendAccepted(shell, recorder, "play.undo", [])
        #expect(undoMade.text?.hasPrefix("Undone. ") == true, "\(undoMade.text ?? "nil")")
        expected.append(undoMade)
        let redo: Plan = try Access.sendAccepted(shell, recorder, "play.redo", [])
        #expect(redo.text?.hasPrefix("Redone. ") == true, "\(redo.text ?? "nil")")
        #expect(redo.haptic == .selection)
        expected.append(redo)

        let log: [Entry] = Array(presenter.feedbackLog.dropFirst(logBase))
        #expect(log == Access.entries(expected))
        #expect(recorder.announcements.announced == Access.texts(expected), "\(recorder.announcements.announced)")
        #expect(recorder.haptics.played == Access.haptics(expected), "\(recorder.haptics.played)")
    }

    /// An outcome is held for `outcomeHold` (research R3): a refusal 0.2 s after the winning commit is logged and felt
    /// (an error haptic) but not spoken, so the win stays the last announcement, also after a flush; a refusal from
    /// 0.5 s after the outcome is spoken again.
    @Test func outcomeIsHeldHalfASecondNotReplaced() async throws {
        let session: ExperienceSession = ExperienceSession()
        defer { session.close() }
        let shell: Access.Shell = try await Access.open(session, seed: 0,
                                                        setUp: try StarlightSurveyorsTest.certifiedPlan(1))
        let presenter: Presenter = shell.presenter
        let recorder: Access.Recorder = Access.record(presenter)
        #expect(Plan.outcomeHold == 0.5)
        let win: Plan = try Access.sendAccepted(shell, recorder, "alignment.commit", [])
        try #require(win.kind == .outcome, "\(win.kind.map { "\($0)" } ?? "nil")")
        let winText: String = try #require(win.text)
        let outcomeAt: Double = recorder.clock.now
        let spoken: Int = recorder.announcements.announced.count
        let felt: Int = recorder.haptics.played.count
        let logged: Int = presenter.feedbackLog.count
        let held: Int = presenter.heldAnnouncements

        recorder.clock.advance(0.2)
        let result: ActionResult = presenter.send("alignment.commit", [], port: shell.port)
        #expect(!result.isAccepted, "a commit after the win is refused")
        let refusal: Plan = Plan.refused(code: result.code)
        #expect(!Plan.speaks(.rejection, at: recorder.clock.now, lastOutcomeAt: outcomeAt))
        #expect(presenter.feedbackLog.count == logged + 1, "the held refusal is logged")
        #expect(presenter.feedbackLog.last == Entry(refusal))
        #expect(presenter.heldAnnouncements == held + 1)
        #expect(recorder.haptics.played.count == felt + 1, "the held refusal is felt")
        #expect(recorder.haptics.played.last == .error)
        #expect(recorder.announcements.announced.count == spoken, "the held refusal is not spoken")
        #expect(presenter.mirror.message == refusal.text, "the panel still shows the sentence")
        recorder.clock.advance(0.4)
        recorder.route.flush()
        #expect(recorder.announcements.announced.last == winText, "the outcome is never replaced")
        #expect(recorder.announcements.announced.count == spoken)

        recorder.clock.advance(0.2)
        #expect(Plan.speaks(.rejection, at: recorder.clock.now, lastOutcomeAt: outcomeAt))
        let again: ActionResult = presenter.send("alignment.commit", [], port: shell.port)
        #expect(!again.isAccepted)
        #expect(recorder.announcements.announced.count == spoken + 1, "from 0.5 s the refusal is spoken")
        #expect(recorder.announcements.announced.last == Plan.refusalText(code: again.code))
    }

    // MARK: Reduce Motion and Reduce Flashing frames (FR-R02G2506-004; SC-R02G2506-003; clarification Q3)

    /// With Reduce Motion, Reduce Flashing or both, `u_motion` is 0: two stills of one planning state 1.3 s apart are
    /// identical; after the commit the constellations crystallize at once (crystal fraction 1 on the first frame), the
    /// lights settle at the won targets (`u_won` = `wonLight(won: true, limit:)`) and two stills of the won state
    /// 1.3 s apart after the fade are identical. Without either, `u_motion` is 1 and the first frame after the commit
    /// starts the crystallization at 0.
    @Test func framesBetweenActionsAreStill() async throws {
        let plan: [Action] = try StarlightSurveyorsTest.certifiedPlan(1)
        let modes: [(motion: Bool, flashing: Bool)] = [(true, false), (false, true), (true, true)]
        let w: Int = Access.stillWidth
        let h: Int = Access.stillHeight
        for mode in modes {
            let what: String = "Reduce Motion \(mode.motion), Reduce Flashing \(mode.flashing)"
            let session: ExperienceSession = ExperienceSession()
            defer { session.close() }
            let shell: Access.Shell = try await Access.open(session, seed: 0, setUp: plan,
                                                            reduceMotion: mode.motion, reduceFlashing: mode.flashing)
            let presenter: Presenter = shell.presenter
            Access.quiet(presenter)
            #expect(presenter.scene.reducedFlash == mode.flashing, "\(what)")
            #expect(presenter.lights.reducedFlash == mode.flashing, "\(what)")
            #expect(presenter.crystalAtOnce, "\(what)")
            #expect(presenter.scene.motion == 0, "\(what): the twinkle, sparkle, dust and pulse stand still")
            let planning: [UInt8] = try StarlightSurveyorsTest.still(session, width: w, height: h, time: 3)
            let planningLate: [UInt8] = try StarlightSurveyorsTest.still(session, width: w, height: h, time: 4.3)
            #expect(StarlightSurveyorsTest.drawnPixels(planning) > 0, "\(what): the still shows the instrument")
            #expect(planning == planningLate, "\(what): a planning state is still between actions")

            let commit: ActionResult = shell.handle(control: "alignment.commit", values: [])
            #expect(commit == .accepted, "\(what): \(commit.code)")
            try StarlightSurveyorsTest.draw(session)
            #expect(presenter.lastSnapshot?.crystalFraction == 1, "\(what): the crystallization shows at once")
            let base: Double = 10
            _ = try StarlightSurveyorsTest.still(session, width: w, height: h, time: base)
            _ = try StarlightSurveyorsTest.still(session, width: w, height: h, time: base + 0.5)
            let early: [UInt8] = try StarlightSurveyorsTest.still(session, width: w, height: h, time: base + 0.6)
            let earlyLights: StarlightSurveyorsLights = presenter.lights
            let late: [UInt8] = try StarlightSurveyorsTest.still(session, width: w, height: h, time: base + 1.9)
            #expect(presenter.lights == earlyLights, "\(what): the lights do not move")
            #expect(presenter.lights.isSettled, "\(what): the lights rest")
            #expect(presenter.lights.won == 1, "\(what): the won level rests at 1")
            #expect(presenter.lights.glow == StarlightSurveyorsLights.glowWon, "\(what): the glow rests once won")
            #expect(presenter.scene.lights == presenter.lights, "\(what): the scene draws the presenter's lights")
            let rest: Double = StarlightSurveyorsInstrumentScene.wonLight(won: true,
                                                                          limit: presenter.scene.glowLimit)
            #expect(presenter.lastWonLight == rest, "\(what): u_won \(presenter.lastWonLight)")
            #expect(presenter.scene.lastCrystal == 1, "\(what): u_crystal")
            #expect(early == late, "\(what): stills 1.3 s apart after the fade are identical")
        }
        let session: ExperienceSession = ExperienceSession()
        defer { session.close() }
        let plain: Access.Shell = try await Access.open(session, seed: 0, setUp: plan + [.commit])
        #expect(plain.presenter.scene.motion == 1, "without either setting the stars twinkle")
        #expect(plain.presenter.lastSnapshot?.crystalFraction == 0, "without either setting f starts at 0")
    }

    // MARK: Sound (FR-R02G2506-006; SC-R02G2506-004; clarification Q4)

    /// The loop plays exactly when wanted, on screen and active, over all 8 combinations, and an audition plays only
    /// then; the sound off makes no player and no voice; each input turning off stops the loop; a failed start leaves
    /// the choice on; a new player is made only for a different recipe or the choice turning on.
    @Test func soundStateTable() throws {
        typealias Recipe = StarlightSurveyorsSoundRecipe
        let opening: Core = try Core.opening(number: 1)
        let wonCore: Core = try StarlightSurveyorsTest.coreAfter(1, try StarlightSurveyorsTest.committedPlan(1))
        try #require(wonCore.play.stage == .won, "\(wonCore.play.stage)")
        let calm: AmbientLoopRecipe = Recipe.recipe(play: opening.play)
        let won: AmbientLoopRecipe = Recipe.recipe(play: wonCore.play)
        try #require(calm != won, "a won play sounds different")
        let sample: StarlightSurveyorsAudition = StarlightSurveyorsAudition.of(quarters: 4, passes: true)

        for combination in 0..<8 {
            let wanted: Bool = combination & 1 != 0
            let onScreen: Bool = combination & 2 != 0
            let active: Bool = combination & 4 != 0
            let factory: StarlightSurveyorsA11yFactory = StarlightSurveyorsA11yFactory()
            let sound: StarlightSurveyorsSound = factory.sound(calm)
            sound.setOnScreen(onScreen)
            sound.setActive(active)
            sound.setWanted(wanted)
            let expected: Bool = wanted && onScreen && active
            #expect(sound.shouldPlay == expected, "combination \(combination)")
            #expect(sound.started == expected, "combination \(combination)")
            #expect(sound.playersMade == (expected ? 1 : 0), "combination \(combination)")
            #expect((factory.made.last?.isPlaying ?? false) == expected, "combination \(combination)")
            #expect(sound.audition(sample) == expected, "combination \(combination)")
            #expect(factory.voices.count == (expected ? 1 : 0), "a voice only when it may sound (\(combination))")
            if !wanted {
                #expect(factory.made.isEmpty, "sound off makes no player (combination \(combination))")
                #expect(sound.player == nil)
                #expect(sound.voice == nil)
            }
        }

        let toggles: StarlightSurveyorsA11yFactory = StarlightSurveyorsA11yFactory()
        let live: StarlightSurveyorsSound = toggles.sound(calm)
        #expect(!live.wanted, "the sound is off by default")
        live.setOnScreen(true)
        live.setWanted(true)
        #expect(live.started)
        live.setActive(false)
        #expect(!live.started, "an inactive scene stops the loop")
        #expect(toggles.made.first?.isPlaying == false)
        live.setActive(true)
        live.setWanted(false)
        #expect(!live.started, "the sound off stops the loop")
        live.setWanted(true)
        #expect(live.playersMade == 1, "the same recipe keeps its player")
        for _ in 0..<10 { live.offer(calm) }
        #expect(live.playersMade == 1, "the same recipe offered again keeps the player")
        live.offer(won)
        #expect(live.playersMade == 2, "a new recipe makes a new player")
        #expect(toggles.recipes == [calm, won])

        let failing: StarlightSurveyorsA11yFactory = StarlightSurveyorsA11yFactory()
        failing.succeeds = false
        let silent: StarlightSurveyorsSound = failing.sound(calm)
        silent.setOnScreen(true)
        silent.setWanted(true)
        #expect(!silent.started, "a failed start leaves the game silent")
        #expect(silent.shouldPlay, "the choice stays on")
    }

    /// The presenter's sound is off by default and, off, makes no player and plays no audition for an accepted turn
    /// (which is still announced); on, on screen and active, an accepted turn and a lock each play the play's
    /// audition once, describing again plays none, the commit plays none and the recipe follows the play; turning it
    /// off silences it again.
    @Test func presenterSoundOffByDefaultAndToggles() throws {
        let presenter: Presenter = Presenter(reduceMotion: true, reduceFlashing: false)
        Access.quiet(presenter)
        let factory: StarlightSurveyorsA11yFactory = StarlightSurveyorsA11yFactory()
        presenter.sound = factory.sound(AmbientLoopRecipe.gentle)
        let opening: Core = try Core.opening(number: 1)
        _ = presenter.describe(opening)
        #expect(!opening.soundOn, "the saved choice is off by default (feature 547)")
        #expect(!presenter.mirror.soundOn, "the sound is off by default: the state's choice is applied")
        #expect(!presenter.sound.wanted)
        #expect(presenter.sound.recipe == StarlightSurveyorsSoundRecipe.recipe(play: opening.play))
        presenter.controlsAppeared()
        presenter.sceneActive(true)
        // A wrapping gimbal (x or z) when the level turns one, so the turn and its return are never at a limit.
        var chosen: StarlightSurveyorsAxis? = opening.play.level.turnable.first
        for candidate in opening.play.level.turnable where candidate != .y {
            chosen = candidate
            break
        }
        let axis: StarlightSurveyorsAxis = try #require(chosen)
        var turned: Core = opening
        let turn: ActionResult = turned.apply(ExperienceAction(control: "gimbal.turn",
                                                               values: [Double(axis.rawValue), 1], step: 0))
        #expect(turn == .accepted, "\(turn.code)")
        _ = presenter.describe(turned)
        #expect(presenter.feedbackLog.count == 1, "the turn is announced")
        #expect(presenter.sound.auditionsPlayed == 0, "the sound off plays no audition")
        #expect(presenter.sound.playersMade == 0, "the sound off makes no player")
        #expect(presenter.sound.player == nil)
        #expect(presenter.sound.voice == nil)
        #expect(factory.made.isEmpty && factory.voices.isEmpty)

        presenter.setSound(on: true)
        #expect(presenter.mirror.soundOn)
        #expect(presenter.sound.shouldPlay)
        #expect(presenter.sound.playersMade == 1, "the choice turning on makes the loop's player")
        #expect(factory.recipes.last == StarlightSurveyorsSoundRecipe.recipe(play: turned.play))
        var back: Core = turned
        let undoTurn: ActionResult = back.apply(ExperienceAction(control: "gimbal.turn",
                                                                 values: [Double(axis.rawValue), -1], step: 0))
        #expect(undoTurn == .accepted, "\(undoTurn.code)")
        _ = presenter.describe(back)
        #expect(presenter.sound.auditionsPlayed == 1, "an accepted turn plays one audition")
        #expect(presenter.sound.lastAudition == StarlightSurveyorsAudition.of(play: back.play))
        _ = presenter.describe(back)
        #expect(presenter.sound.auditionsPlayed == 1, "describing again plays none")
        var locked: Core = back
        let lock: ActionResult = locked.apply(ExperienceAction(control: "checkpoint.lock", values: [], step: 0))
        #expect(lock == .accepted, "\(lock.code)")
        _ = presenter.describe(locked)
        #expect(presenter.sound.auditionsPlayed == 2, "a lock plays one audition")
        #expect(presenter.sound.lastAudition == StarlightSurveyorsAudition.of(play: locked.play))
        var committed: Core = locked
        let commit: ActionResult = committed.apply(ExperienceAction(control: "alignment.commit", values: [], step: 0))
        #expect(commit == .accepted, "\(commit.code)")
        #expect(committed.play.stage != .playing, "the commit ends the play")
        _ = presenter.describe(committed)
        #expect(presenter.sound.auditionsPlayed == 2, "the commit plays no audition")
        #expect(presenter.sound.recipe == StarlightSurveyorsSoundRecipe.recipe(play: committed.play))
        #expect(presenter.feedbackLog.last?.kind == .outcome, "the commit is announced as the outcome")

        presenter.setSound(on: false)
        #expect(!presenter.mirror.soundOn)
        #expect(!presenter.sound.shouldPlay)
        #expect(factory.made.last?.isPlaying == false, "the sound off stops the loop")
        if committed.play.stage == .failed {
            var undone: Core = committed
            let undo: ActionResult = undone.apply(ExperienceAction(control: "play.undo", values: [], step: 0))
            #expect(undo == .accepted, "\(undo.code)")
            _ = presenter.describe(undone)
            #expect(presenter.sound.auditionsPlayed == 2, "no audition once the sound is off")
        }
        presenter.controlsDisappeared()
    }

    // MARK: Tier-safe presentation (FR-R02G2506-007, 008; SC-R02G2506-005)

    /// The same scripted session (a refused undo, level 1's certified plan, undo, redo and the commit, an off-screen
    /// still at fixed times after each step) at level-0, level-1, level-2 and in the fallback gives equal feedback
    /// logs, sound decisions (the recipes of the loops made and the auditions played) and eased levels after every
    /// step; then, mid-fade and mid-crystallization, a memory warning and a tier change reset no eased level,
    /// crystal start, feedback log or sound state, and the next frame continues the fade.
    @Test func feedbackLogsAreEqualAtEveryTierAndInTheFallback() async throws {
        let certified: [Action] = try StarlightSurveyorsTest.certifiedPlan(1)
        var logs: [[Entry]] = []
        var recipes: [[AmbientLoopRecipe]] = []
        var auditions: [[StarlightSurveyorsAudition]] = []
        var levels: [[StarlightSurveyorsLights]] = []
        let cases: [(tier: Int, broken: Bool)] = [(0, false), (1, false), (2, false), (0, true)]
        for entry in cases {
            let what: String = entry.broken ? "fallback" : "level-\(entry.tier)"
            let session: ExperienceSession = ExperienceSession()
            defer { session.close() }
            session.qualityPin = entry.tier
            let configure: (Presenter) -> Void = { (presenter: Presenter) in
                if entry.broken { presenter.breakInstrumentShader() }
            }
            let shell: Access.Shell = try await Access.open(session, seed: 0, configure: configure)
            let presenter: Presenter = shell.presenter
            Access.quiet(presenter)
            let factory: StarlightSurveyorsA11yFactory = StarlightSurveyorsA11yFactory()
            Access.soundOn(presenter, factory)
            #expect(shell.engine.qualityTier == entry.tier, "\(what)")
            #expect((presenter.fallbackReason != nil) == entry.broken, "\(what)")
            let logBase: Int = presenter.feedbackLog.count
            let run: (lights: [StarlightSurveyorsLights], time: Double) = try Access.scriptedSession(session, shell)
            let log: [Entry] = Array(presenter.feedbackLog.dropFirst(logBase))
            #expect(log.count == certified.count + 4, "\(what): \(log.count) entries")
            #expect(log.first?.kind == .rejection, "\(what)")
            #expect(log.last?.kind == .outcome && log.last?.haptic == .success, "\(what): the commit wins")
            #expect(presenter.sound.auditionsPlayed == certified.count + 2, "\(what): one audition per playing step")
            logs.append(log)
            recipes.append(factory.recipes)
            auditions.append(factory.auditions)
            levels.append(run.lights)

            let lights: StarlightSurveyorsLights = presenter.lights
            #expect(!lights.isSettled, "\(what): the won fade is under way")
            let fraction: Double = presenter.lastSnapshot?.crystalFraction ?? -1
            #expect(fraction > 0 && fraction < 1, "\(what): the crystallization is under way (\(fraction))")
            let start: Double? = presenter.crystalStart
            #expect(start != nil, "\(what): the crystal started")
            let feedback: [Entry] = presenter.feedbackLog
            let recipe: AmbientLoopRecipe = presenter.sound.recipe
            presenter.shedCaches()
            session.qualityPin = (entry.tier + 1) % Core.qualityTiers
            #expect(presenter.lights == lights, "\(what): the eased levels stay")
            #expect(presenter.crystalStart == start, "\(what): the crystal start stays")
            #expect(presenter.feedbackLog == feedback, "\(what): the feedback log stays")
            #expect(presenter.sound.recipe == recipe, "\(what): the sound's recipe stays")
            #expect(presenter.sound.wanted && presenter.mirror.soundOn, "\(what): the sound choice stays")
            _ = try StarlightSurveyorsTest.still(session, width: Access.stillWidth, height: Access.stillHeight,
                                                 time: run.time + 0.05)
            #expect(presenter.lights.won >= lights.won, "\(what): the fade continues, never restarts")
            #expect(presenter.lights.won > 0, "\(what): the blaze is not reset to dark")
            #expect(presenter.crystalStart == start, "\(what): the crystallization continues, never restarts")
            #expect(presenter.feedbackLog == feedback, "\(what): a frame after the change routes nothing")
            presenter.controlsDisappeared()
        }
        try #require(logs.count == cases.count)
        for index in 1..<logs.count {
            #expect(logs[index] == logs[0], "case \(index) gives the same feedback log as level-0")
            #expect(recipes[index] == recipes[0], "case \(index) makes loops of the same recipes as level-0")
            #expect(auditions[index] == auditions[0], "case \(index) plays the same auditions as level-0")
            #expect(levels[index] == levels[0], "case \(index) eases the same levels as level-0")
        }
    }
}
#endif
