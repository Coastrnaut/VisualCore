// ErosionPainterAccessibilityTests — feature 526 (R02-G23-06) T-R02G2306-005 (FR-R02G2306-001 … 009;
// SC-R02G2306-001 … 005; clarifications Q1–Q5). On the simulator, through the one app's session host, ported from
// Mycelium Architect's feature-516 tests. Recorded feedback: the presenter's route is an `ExperienceFeedback` with a
// `RecordingHapticSink`, a `RecordingAnnouncementSink`, a clock moved by hand (1 s before every action, beyond the
// haptic planner's 0.05 s and the announcement planner's 0.5 s) and VoiceOver reported running; the presenter's own
// `feedbackLog` holds every routed plan. Every expected text is built from `ErosionPainterFeedbackPlan`
// (`after(old:new:)`, `refused(code:)`, `refusalText(code:)`, `hint(text:)`, `summaryText(core:cursor:)`) on the cores
// captured before and after each step. The tests describe the current core after every action, so the presenter's
// latest core is the current one; describing the same core again routes nothing.
// Labels and values: the `.accessibilityLabel` / `.accessibilityValue` modifiers are not inspectable from a unit test
// (SwiftUI's accessibility tree), so the panel's source is read (`#filePath`): every control's modifier run up to its
// identifier carries a label and a value; the cursor's column and row and the shown epoch carry an adjustable action
// with the words of clarification Q4 ("column c of W, …", "row r of H, …", "epoch e of E"); Sound is a Button reading
// "on" or "off"; the summary element reads the plan's words; no segmented picker. Every value the panel reads from the
// mirror is non-empty words once level 1 is described. The adjustable column and row clamp to the board and the shown
// epoch moves through `erosion.show` (presentation only, never announced). Level 1 (seed 0) is won with the
// accessibility operations alone, following its certified plan (the adjustable column and row steer the cursor, then
// Raise, Lower, Spillway, Rain or Clear rain, then Run); every step is announced as `after(old:new:)` and the win as an
// outcome with a success haptic and 3 stars. A scripted sequence on level 1 (a shown epoch, refusals of every reachable
// kind, a failed run, a refusal after it, undo, a redo restoring the failure, undo, the next certified action, undo and
// redo) and a revealed hint record exactly the plans' texts and haptics; every refusal reads the plan's sentence with
// an error haptic and the panel shows exactly that sentence. Frames: with Reduce Motion, Reduce Flashing or both,
// `u_motion` is 0, so two stills of the same won state at different frame times keep the eased lights at the won
// targets and are byte-identical. Under Reduce Flashing the won level brightens over at least 0.4 s of frame time
// (sampled at 1/60 s), in the shader path and in fallback mode (`breakBoardShader()` before setup; the fallback board
// is rebuilt per tenth of the level, not per frame, and its pixels brighten); adversarial flicker (a change undone and
// redone and the shown epoch stepped back and forth every frame) crosses no eased level's half range more than 3 times
// per second; `ErosionPainterBoardScene.blendedColours(off:on:level:)` and `wonColours(_:)` are checked without a host.
// Sound: the state table (wanted × on screen × active) uses an `ErosionPainterSound` with injected recording loops and
// voices; the presenter's own toggle off, off screen or inactive plays no audition and makes no player; one test turns
// the presenter's sound on screen (the shared ambient loop and one-shot players): a move of the cursor plays
// `ErosionPainterAudition.of(column:canChange:)` of the new cursor cell once, a clamped move and a preview none, an
// accepted change of the cursor cell once and a change elsewhere none. Tiers: the same scripted session at level-0,
// level-1, level-2 and in the fallback gives equal feedback logs and equal sound decisions (the recipes offered and the
// cursor's audition), and a tier change or a memory warning resets no eased level, feedback log or sound state.
// Explicit timestamps, synthetic data, explicit types, plain loops, no sleep (except the bounded hint-search poll of
// the teaching helpers), no wall-clock assertion; each test well under 10 s.
// Feature 527 (R02-G23-07) T-R02G2307-006: the Sound button's source now saves the choice (`saveSound(on:
// !mirror.soundOn)`, sending `settings.sound`); `setSound(on:)`, which these tests drive, stays the presenter's
// presentation-only path.
#if os(iOS)
import CoreGraphics
@testable import ErosionPainterCore
@testable import ErosionPainterExperience
import Foundation
import Testing
import VisualCoreAudioDSP
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation
import VisualCoreUI

/// A clock the accessibility tests move by hand.
@MainActor
final class ErosionPainterA11yClock {
    /// The current time in seconds.
    var now: Double = 100

    /// Moves the clock forward by `seconds`.
    func advance(_ seconds: Double = 1) { now += seconds }
}

/// A loop player that records what it was asked; `play()` fails when `succeeds` is false.
@MainActor
final class ErosionPainterA11yLoop: ErosionPainterLoopPlaying {
    /// Whether `play()` may play.
    var isEnabled: Bool = false
    /// Whether the loop plays.
    private(set) var isPlaying: Bool = false
    /// How many times `play()` was called.
    private(set) var plays: Int = 0
    /// How many times `stop()` was called.
    private(set) var stops: Int = 0
    /// Whether `play()` succeeds.
    let succeeds: Bool

    /// A fake loop whose `play()` succeeds when `succeeds` is true.
    init(succeeds: Bool) {
        self.succeeds = succeeds
    }

    /// Starts the loop when enabled and `succeeds`; false otherwise.
    @discardableResult
    func play() -> Bool {
        plays += 1
        guard isEnabled, succeeds else { return false }
        isPlaying = true
        return true
    }

    /// Stops the loop.
    func stop() {
        stops += 1
        isPlaying = false
    }
}

/// An audition voice that records what it was asked to play (no audio).
@MainActor
final class ErosionPainterA11yVoice: ErosionPainterAuditionPlaying {
    /// Every audition played, oldest first.
    private(set) var played: [ErosionPainterAudition] = []
    /// How many times `stop()` was called.
    private(set) var stops: Int = 0

    /// A silent recording voice.
    init() {}

    /// Records `audition`; true when it has partials.
    @discardableResult
    func play(_ audition: ErosionPainterAudition) -> Bool {
        played.append(audition)
        return !audition.partials.isEmpty
    }

    /// Records a stop.
    func stop() { stops += 1 }
}

/// Makes fake loops and voices and keeps them.
@MainActor
final class ErosionPainterA11yLoopFactory {
    /// Whether the loops made from now on succeed in `play()`.
    var succeeds: Bool = true
    /// Every loop made, oldest first.
    private(set) var made: [ErosionPainterA11yLoop] = []
    /// The recipe of every loop made, oldest first.
    private(set) var recipes: [AmbientLoopRecipe] = []
    /// Every voice made, oldest first.
    private(set) var voices: [ErosionPainterA11yVoice] = []

    /// Makes and keeps one fake loop for `recipe`.
    func make(_ recipe: AmbientLoopRecipe) -> ErosionPainterA11yLoop {
        let loop: ErosionPainterA11yLoop = ErosionPainterA11yLoop(succeeds: succeeds)
        made.append(loop)
        recipes.append(recipe)
        return loop
    }

    /// Makes and keeps one fake voice.
    func makeVoice() -> ErosionPainterA11yVoice {
        let voice: ErosionPainterA11yVoice = ErosionPainterA11yVoice()
        voices.append(voice)
        return voice
    }

    /// A sound policy starting from `recipe` that makes its players and its voice here.
    func sound(_ recipe: AmbientLoopRecipe) -> ErosionPainterSound {
        let player: (AmbientLoopRecipe) -> any ErosionPainterLoopPlaying = { (next: AmbientLoopRecipe) in
            self.make(next)
        }
        let voice: () -> any ErosionPainterAuditionPlaying = { self.makeVoice() }
        return ErosionPainterSound(recipe: recipe, makePlayer: player, makeVoice: voice)
    }
}

/// Helpers of the accessibility tests.
@MainActor
enum ErosionPainterA11y {
    /// The experience's shell.
    typealias Shell = ErosionPainterTest.Shell
    /// The feedback plan.
    typealias Plan = ErosionPainterFeedbackPlan
    /// The adapter.
    typealias Core = ErosionPainterExperienceCore
    /// The presenter.
    typealias Presenter = ErosionPainterPresenter
    /// The mirror.
    typealias Mirror = ErosionPainterMirror
    /// A kernel action.
    typealias Action = ErosionPainterAction

    /// A recording route on a presenter.
    struct Recorder {
        /// The haptics played, in order.
        let haptics: RecordingHapticSink
        /// The announcements posted, in order.
        let announcements: RecordingAnnouncementSink
        /// The clock of the route.
        let clock: ErosionPainterA11yClock
    }

    /// The still width of the frame tests (aspect 1.5, the open view's).
    nonisolated static let stillWidth: Int = 96
    /// The still height of the frame tests.
    nonisolated static let stillHeight: Int = 64
    /// The impossible day of the refusal script (2027 is not a leap year).
    nonisolated static let impossibleDate: [Double] = [2027, 2, 29]

    /// The controls of the panel by identifier name whose identifier is written literally: each needs a label and a
    /// value (clarification Q4). The tool buttons (built by `toolButton(_:title:name:)`) and the plain texts are read
    /// elsewhere.
    nonisolated static let controlNames: [String] = [
        "sound", "summary", "dismiss-tutorial", "hint", "apply", "inspect-none", "column-minus", "column-plus",
        "row-minus", "row-plus", "column", "row", "cell", "raise", "lower", "spillway", "rain", "clear", "epoch-minus",
        "epoch", "epoch-plus", "run", "undo", "redo", "next-level", "reset-view", "campaign", "daily", "practice",
        "level-minus", "level-plus", "play-level", "level-picked",
    ]
    /// The adjustable elements (increment and decrement) with the value each reads and the operation it calls.
    nonisolated static let adjustables: [(name: String, value: String, call: String)] = [
        ("column", ".accessibilityValue(mirror.columnValue)", "adjust(direction, column: true)"),
        ("row", ".accessibilityValue(mirror.rowValue)", "adjust(direction, row: true)"),
        ("epoch", ".accessibilityValue(mirror.epochValue)", "adjust(direction, epoch: true)"),
    ]

    /// The refusal codes of clarification Q1 with their sentences; any other code reads "That action is not available
    /// now.".
    nonisolated static let refusalSentences: [(code: String, text: String)] = [
        ("r02-g23.stage", "The play is over: undo a failed run or go to the next level."),
        ("r02-g23.action", "That cell cannot be changed that way (off the board, not editable, above the ceiling, "
            + "below the floor, no reserve left, an outlet, off the rain sites, already rained on, the cloud limit "
            + "reached or no cloud to clear), or there is nothing to undo or redo."),
        ("r02-g23.budget", "No actions are left: run the erosion or undo a change."),
        ("r02-g23.stale", "The play changed before the action arrived."),
        ("r02-g23.level", "The next level could not be made."),
        ("r02-g23.generation", "The next level could not be made."),
        ("r02-g23.locked", "That level is not open yet."),
        ("r02-g23.date", "That date cannot be used."),
        ("r02-g23.not-whole", "The column, row and epoch must be whole numbers."),
        ("r02-g23.epoch", "Only the epochs the erosion has run can be shown."),
        ("r02-g23.malformed", "That action is not available now."),
        ("action.out-of-range", "That action is not available now."),
    ]

    /// Opens level `number` (seed `number − 1`) at a 360 × 240-point view (one frame drawn, the epochs run shown) and
    /// describes the opening so the presenter holds the latest core. `configure` runs on the presenter before setup.
    static func open(_ session: ExperienceSession, number: Int = 1, reduceMotion: Bool = false,
                     reduceFlashing: Bool = false,
                     configure: ((Presenter) -> Void)? = nil) async throws -> Shell {
        let shell: Shell = try await ErosionPainterTest.open(session, seed: UInt64(number - 1),
                                                             reduceMotion: reduceMotion,
                                                             reduceFlashing: reduceFlashing,
                                                             size: CGSize(width: 360, height: 240),
                                                             configure: configure)
        let opening: Core = try core(shell)
        _ = shell.presenter.describe(opening)
        return shell
    }

    /// Injects a recording feedback route (VoiceOver running, the test's clock) into the presenter.
    static func record(_ presenter: Presenter) -> Recorder {
        let haptics: RecordingHapticSink = RecordingHapticSink()
        let announcements: RecordingAnnouncementSink = RecordingAnnouncementSink()
        let clock: ErosionPainterA11yClock = ErosionPainterA11yClock()
        presenter.feedback = ExperienceFeedback(hapticSink: haptics, announcementSink: announcements,
                                                clock: { clock.now }, voiceOverRunning: { true })
        return Recorder(haptics: haptics, announcements: announcements, clock: clock)
    }

    /// Injects a route that records into throwaway sinks with VoiceOver off (no system haptic or announcement).
    static func quiet(_ presenter: Presenter) {
        presenter.feedback = ExperienceFeedback(hapticSink: RecordingHapticSink(),
                                                announcementSink: RecordingAnnouncementSink(),
                                                voiceOverRunning: { false })
    }

    /// The current core of `shell`.
    static func core(_ shell: Shell) throws -> Core {
        try ErosionPainterTest.core(shell)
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

    /// "a actions left" ("1 action left" for one), as the summary words it.
    static func actionsLeftWords(_ count: Int) -> String {
        count == 1 ? "1 action left" : "\(count) actions left"
    }

    /// The first sentence of an accepted `action` (clarification Q1); empty for the run.
    static func changeWords(_ action: Action) -> String {
        switch action {
        case let .raise(cell): return "Raised " + cell.words + "."
        case let .lower(cell): return "Lowered " + cell.words + "."
        case let .spillway(cell): return "Spillway cut at " + cell.words + "."
        case let .rain(cell): return "Rain cloud placed at " + cell.words + "."
        case let .clearRain(cell): return "Rain cloud cleared from " + cell.words + "."
        case .run: return ""
        }
    }

    /// The cell an action acts on, or nil (the run).
    static func cell(of action: Action) -> ErosionPainterCell? {
        switch action {
        case let .raise(cell), let .lower(cell), let .spillway(cell), let .rain(cell), let .clearRain(cell):
            return cell
        case .run: return nil
        }
    }

    // MARK: The panel's operations (what each adjustable element's increment and decrement does)

    /// Steers the panel's cursor to `cell` with the adjustable column and row only (one step each). Returns the
    /// operations made.
    @discardableResult
    static func steerCursor(_ presenter: Presenter, to cell: ErosionPainterCell) -> Int {
        var operations: Int = 0
        let mirror: Mirror = presenter.mirror
        for _ in 0..<64 {
            if mirror.cursorColumn == cell.column { break }
            presenter.moveCursor(columns: mirror.cursorColumn < cell.column ? 1 : -1, rows: 0)
            operations += 1
        }
        for _ in 0..<64 {
            if mirror.cursorRow == cell.row { break }
            presenter.moveCursor(columns: 0, rows: mirror.cursorRow < cell.row ? 1 : -1)
            operations += 1
        }
        return operations
    }

    /// What the accessibility operations send for the certified `action` (the cursor already steered): the panel's
    /// Raise, Lower, Spillway, Rain or Clear rain on the cursor cell, or Run.
    static func operation(_ mirror: Mirror, _ action: Action) -> (control: String, values: [Double]) {
        let cell: [Double] = [Double(mirror.cursorColumn), Double(mirror.cursorRow)]
        switch action {
        case .raise: return ("cell.raise", cell)
        case .lower: return ("cell.lower", cell)
        case .spillway: return ("cell.spillway", cell)
        case .rain: return ("cell.rain", cell)
        case .clearRain: return ("cell.clear", cell)
        case .run: return ("erosion.run", [])
        }
    }

    // MARK: Sending

    /// Sends the accepted `control` with `values` through the presenter one clock second later, describes the new
    /// core, and expects exactly one routed plan equal to `after(old:new:)` of the cores before and after, posted to
    /// the sinks; describing it again routes nothing; the panel's message is cleared and the summary follows. Returns
    /// the plan.
    @discardableResult
    static func accepted(_ shell: Shell, _ recorder: Recorder, _ control: String, _ values: [Double],
                         sourceLocation: SourceLocation = #_sourceLocation) throws -> Plan {
        let presenter: Presenter = shell.presenter
        let old: Core = try core(shell)
        let logBefore: Int = presenter.feedbackLog.count
        recorder.clock.advance()
        let result: ActionResult = presenter.send(control, values, port: shell.port)
        #expect(result == .accepted, "\(control) \(values): \(result.code)", sourceLocation: sourceLocation)
        let new: Core = try core(shell)
        _ = presenter.describe(new)
        let plan: Plan = Plan.after(old: old, new: new)
        #expect(plan.text != nil, "\(control) is announced", sourceLocation: sourceLocation)
        #expect(presenter.feedbackLog.count == logBefore + 1, "\(control) routes one plan",
                sourceLocation: sourceLocation)
        #expect(presenter.feedbackLog.last == plan, sourceLocation: sourceLocation)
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
        #expect(presenter.mirror.summary == Plan.summaryText(core: new, cursor: presenter.mirror.cursor),
                sourceLocation: sourceLocation)
        return plan
    }

    /// Sends the refused `control` with `values` through the presenter one clock second later; expects a refusal, an
    /// unchanged digest, the refusal plan routed (kind `rejection`, haptic `error`), exactly its words in the panel and
    /// the bare code in `refusalLog`. Returns the plan and the bare code.
    @discardableResult
    static func refused(_ shell: Shell, _ recorder: Recorder, _ control: String, _ values: [Double],
                        sourceLocation: SourceLocation = #_sourceLocation) throws -> (plan: Plan, code: String) {
        let presenter: Presenter = shell.presenter
        let digest: String = try ErosionPainterTest.digest(shell)
        let logBefore: Int = presenter.feedbackLog.count
        let playedBefore: Int = recorder.haptics.played.count
        recorder.clock.advance()
        let result: ActionResult = presenter.send(control, values, port: shell.port)
        #expect(!result.isAccepted, "\(control) \(values) is refused", sourceLocation: sourceLocation)
        let plan: Plan = Plan.refused(code: result.code)
        #expect(plan.kind == .rejection, sourceLocation: sourceLocation)
        #expect(plan.haptic == .error, sourceLocation: sourceLocation)
        #expect(plan.text == Plan.refusalText(code: result.code), sourceLocation: sourceLocation)
        #expect(presenter.feedbackLog.count == logBefore + 1, "a refusal routes one plan",
                sourceLocation: sourceLocation)
        #expect(presenter.feedbackLog.last == plan, sourceLocation: sourceLocation)
        #expect(presenter.mirror.message == plan.text, "the panel shows exactly the plan's words",
                sourceLocation: sourceLocation)
        let bare: String = Mirror.bareCode(result.code)
        #expect(presenter.refusalLog.last == bare, sourceLocation: sourceLocation)
        #expect(recorder.haptics.played.count == playedBefore + 1, sourceLocation: sourceLocation)
        #expect(recorder.haptics.played.last == .error, "a refusal plays an error haptic",
                sourceLocation: sourceLocation)
        #expect(recorder.announcements.announced.last == plan.text, sourceLocation: sourceLocation)
        let after: String = try ErosionPainterTest.digest(shell)
        #expect(after == digest, "a refusal changes nothing", sourceLocation: sourceLocation)
        let count: Int = presenter.feedbackLog.count
        try describe(shell)
        #expect(presenter.feedbackLog.count == count, "describing after a refusal routes nothing",
                sourceLocation: sourceLocation)
        return (plan, bare)
    }

    /// The set-up of level 1 whose run fails (the teaching helpers' search) and the certified action that follows
    /// it, if any.
    static func failingCase() throws -> (setUp: [Action], next: Action?) {
        let setUp: [Action] = try #require(try ErosionPainterTeaching.failingSetUp(), "level 1 has a failing run")
        let plan: [Action] = try ErosionPainterTest.certifiedPlan(1)
        let next: Action? = plan.indices.contains(setUp.count) ? plan[setUp.count] : nil
        return (setUp, next)
    }

    // MARK: The panel's source

    /// The panel's source text (`Experience/ErosionPainterControls.swift`, beside this test's folder).
    static func panelSource() throws -> String {
        let tests: URL = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        let file: URL = tests.deletingLastPathComponent().appendingPathComponent("Experience")
            .appendingPathComponent("ErosionPainterControls.swift")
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

    /// The scripted session of the tier test, through the presenter on `shell` with a frame drawn and the core
    /// described after each step: a refused undo, the certified plan of level 1, undo, redo and the run.
    static func scriptedSession(_ session: ExperienceSession, _ shell: Shell) throws {
        let presenter: Presenter = shell.presenter
        var steps: [(control: String, values: [Double])] = [("play.undo", [])]
        for action in try ErosionPainterTest.certifiedPlan(1) { steps.append(ErosionPainterTest.control(action)) }
        steps.append(("play.undo", []))
        steps.append(("play.redo", []))
        steps.append(("erosion.run", []))
        for step in steps {
            _ = presenter.send(step.control, step.values, port: shell.port)
            try ErosionPainterTest.draw(session)
            try describe(shell)
        }
    }

    /// The eased levels of `lights` as one sample, each normalised to 0 … 1 over its own range: the glow over
    /// ``ErosionPainterLights/glowFailed`` … ``ErosionPainterLights/glowWon``, the won look, then each shell of `keys`
    /// in order (0 for a shell the lights do not hold).
    static func sample(_ lights: ErosionPainterLights, keys: [ErosionPainterShellKey]) -> [Double] {
        let low: Double = ErosionPainterLights.glowFailed
        let high: Double = ErosionPainterLights.glowWon
        var values: [Double] = [min(max((lights.glow - low) / (high - low), 0), 1), lights.won]
        for key in keys { values.append(lights.shells[key] ?? 0) }
        return values
    }
}

/// The accessibility, comfort, sound and tier tests of Erosion Painter's presenter, scene and panel.
@MainActor
@Suite(.serialized) struct ErosionPainterAccessibilityTests {
    /// The helpers.
    typealias Access = ErosionPainterA11y
    /// The feedback plan.
    typealias Plan = ErosionPainterFeedbackPlan
    /// The presenter.
    typealias Presenter = ErosionPainterPresenter
    /// The adapter.
    typealias Core = ErosionPainterExperienceCore
    /// The mirror.
    typealias Mirror = ErosionPainterMirror
    /// A kernel action.
    typealias Action = ErosionPainterAction

    // MARK: Labels, values and the summary element (FR-R02G2306-001, 005; SC-R02G2306-001; clarification Q4)

    /// The panel's source gives every control a label and a value before its identifier; the column, row and shown
    /// epoch an adjustable action with the values of clarification Q4; Sound is a Button reading "on" or "off"; the
    /// summary element reads the mirror's summary; the panel keeps a 520-point readable width, lays its rows out as
    /// columns at accessibility text sizes and has no segmented picker; the new identifiers are listed once.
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
            #expect(run?.contains(entry.value) == true, "\(entry.name) reads its words")
            #expect(run?.contains(entry.call) == true, "\(entry.name) adjusts through the panel's operation")
        }
        let words: [String] = [
            "if column { moveCursor(columns: step, rows: 0) }",
            "if row { moveCursor(columns: 0, rows: step) }",
            "if epoch { send(\"erosion.show\", [Double(mirror.epoch(moved: step))]) }",
            "presenter.moveCursor(columns: columns, rows: rows)",
            "Button(\"Column -\") { moveCursor(columns: -1, rows: 0) }",
            "Button(\"Row +\") { moveCursor(columns: 0, rows: 1) }",
            "Button(mirror.soundOn ? \"Sound: on\" : \"Sound: off\")",
            "if typeSize.isAccessibilitySize {",
            ".frame(maxWidth: Self.readableWidth, alignment: .leading)",
            ".onAppear { presenter?.controlsAppeared() }",
            ".onDisappear { presenter?.controlsDisappeared() }",
            "presenter?.sceneActive(phase == .active)",
            "toolButton(.raise, title: \"Raise tool\", name: \"tool-raise\")",
        ]
        for word in words {
            #expect(source.contains(word), "the panel's source holds \(word)")
        }
        #expect(!source.contains("HStack(spacing: 16)"), "every row wraps into a column at accessibility sizes")
        #expect(!source.contains(".pickerStyle(.segmented)"), "never a segmented picker")
        #expect(!source.contains("Toggle("), "the Sound toggle is a Button")
        let sound: Substring? = Access.modifierRun("sound", in: source)
        #expect(sound?.contains("mirror.soundOn ? \"on\" : \"off\"") == true, "Sound reads on or off")
        // Since feature 527 (R02-G23-07) T-R02G2307-006 the button saves the choice through `settings.sound`.
        #expect(sound?.contains("saveSound(on: !mirror.soundOn)") == true, "the button saves the sound choice")
        let summary: Substring? = Access.modifierRun("summary", in: source)
        #expect(summary?.contains(".accessibilityValue(mirror.summary)") == true, "the summary reads the plan's words")
        #expect(ErosionPainterControls.readableWidth == 520)
        let names: [String] = ErosionPainterControls.identifierNames
        #expect(Set(names).count == names.count, "every identifier name is listed once")
        for name in ["column", "row", "summary", "sound", "epoch"] {
            #expect(names.contains(name), "\(name) is listed")
        }
    }

    /// After level 1 is described every value the panel reads is non-empty words in the words of clarification Q4; the
    /// summary element equals `summaryText(core:cursor:)` of the opening and the cursor cell; describing the opening
    /// routes nothing; the sound is off; refusals read in the plan's words, with or without the engine's prefix, while
    /// a preview's refusal keeps its lower-case words.
    @Test func everyControlHasANonEmptyValueInWords() throws {
        let presenter: Presenter = Presenter(reduceMotion: false, reduceFlashing: false)
        Access.quiet(presenter)
        let core: Core = try Core.opening(number: 1)
        _ = presenter.describe(core)
        let mirror: Mirror = presenter.mirror
        let level: ErosionPainterLevel = core.play.level
        let hintValue: String = mirror.hintLevel == 0 ? "none shown" : "level \(mirror.hintLevel) of 3"
        let orbitValue: String = mirror.orbited ? "orbited" : "authored"
        let soundValue: String = mirror.soundOn ? "on" : "off"
        let values: [String] = [mirror.summary, mirror.columnValue, mirror.rowValue, mirror.epochValue,
                                mirror.cellLabel, mirror.measureLabel, mirror.actionsMadeLabel, mirror.nextLevelLabel,
                                mirror.toolLabel, hintValue, orbitValue, soundValue, mirror.status, mirror.goalLabel,
                                mirror.targetLabel, mirror.ledgerLabel, mirror.levelLabel(mirror.pickedLevel)]
        var index: Int = 0
        for value in values {
            #expect(!value.trimmingCharacters(in: .whitespaces).isEmpty, "value \(index) is empty")
            index += 1
        }
        #expect(mirror.budget > 0, "Undo and Redo read the actions made of a positive budget")
        #expect(mirror.actionsMadeLabel == "0 actions made", "\(mirror.actionsMadeLabel)")
        #expect(mirror.nextLevelLabel == "no further level open", "before a win")
        #expect(hintValue == "none shown")
        #expect(orbitValue == "authored")
        #expect(soundValue == "off", "the Sound toggle is off by default")
        #expect(mirror.status == "Ready", "\(mirror.status)")

        // The adjustables' words (clarification Q4).
        let cell: ErosionPainterCell = mirror.cursor
        let words: String = level.cellDescription(cell, arrangement: core.play.arrangement, report: core.play.report)
        #expect(mirror.columnValue == "column \(cell.column + 1) of \(level.width), " + words, "\(mirror.columnValue)")
        #expect(mirror.rowValue == "row \(cell.row + 1) of \(level.height), " + words, "\(mirror.rowValue)")
        #expect(mirror.epochValue == "epoch \(core.shownEpoch) of \(core.play.report.epochs.count)",
                "\(mirror.epochValue)")

        // The summary element (clarification Q4).
        let summary: String = Plan.summaryText(core: core, cursor: mirror.cursor)
        #expect(mirror.summary == summary, "\(mirror.summary)")
        #expect(presenter.summaryText == summary)
        #expect(mirror.summary.hasPrefix(Access.actionsLeftWords(core.play.actionsLeft).capitalizedForTest + ". "),
                "\(mirror.summary)")
        #expect(mirror.summary.contains(". Cursor: " + words + ". "), "\(mirror.summary)")
        #expect(mirror.summary.contains(". Shown: epoch \(core.shownEpoch) of \(core.play.report.epochs.count). "),
                "\(mirror.summary)")
        #expect(mirror.summary.hasSuffix(". Level 1, band 1."), "\(mirror.summary)")
        #expect(presenter.feedbackLog.isEmpty, "describing the opening plans nothing")

        // Refusals read in the plan's words (clarification Q1), with or without the engine's prefix.
        for entry in Access.refusalSentences {
            let plan: Plan = Plan.refused(code: entry.code)
            #expect(plan.text == entry.text, "\(entry.code): \(plan.text ?? "nil")")
            #expect(plan.kind == .rejection)
            #expect(plan.haptic == .error)
            #expect(Plan.refusalText(code: entry.code) == entry.text)
            #expect(Plan.refusalText(code: Plan.rulePrefix + entry.code) == entry.text, "\(entry.code) prefixed")
            #expect(Mirror.refusalMessage(code: Mirror.rulePrefix + entry.code) == entry.text,
                    "the panel shows the plan's sentence for \(entry.code)")
            #expect(Mirror.refusalText(code: entry.code) == entry.text)
            #expect(!(Mirror.refusalMessage(code: entry.code).hasPrefix("That change was refused")))
        }
        let previewWords: String = "no actions are left: run the erosion or undo a change"
        #expect(Mirror.previewReasonText(code: "r02-g23.budget") == previewWords,
                "a preview's refusal keeps its lower-case words")
        #expect(Plan.hint(text: "Raise the ground").kind == .state)
        #expect(Plan.hint(text: "Raise the ground").haptic == nil)
    }

    /// The adjustable column and row clamp to the board and the shown epoch moves through `erosion.show`, presentation
    /// only (no plan, no haptic, the play and the digest unchanged; the summary names the cursor cell and the shown
    /// epoch); with the sound off no audition plays.
    @Test func adjustablesChangeOnlyThePresentation() async throws {
        let session: ExperienceSession = ExperienceSession()
        defer { session.close() }
        let shell: Access.Shell = try await Access.open(session, number: 1)
        let presenter: Presenter = shell.presenter
        let recorder: Access.Recorder = Access.record(presenter)
        let mirror: Mirror = presenter.mirror
        let opening: Core = try Access.core(shell)
        let digest: String = try ErosionPainterTest.digest(shell)
        let logBase: Int = presenter.feedbackLog.count
        let width: Int = opening.play.level.width
        let height: Int = opening.play.level.height

        // The column and row clamp at the board's edges.
        for _ in 0..<(width + 2) { presenter.moveCursor(columns: 1, rows: 0) }
        #expect(mirror.cursorColumn == width - 1, "the column clamps at the east edge")
        #expect(mirror.columnValue.hasPrefix("column \(width) of \(width), "), "\(mirror.columnValue)")
        for _ in 0..<(height + 2) { presenter.moveCursor(columns: 0, rows: 1) }
        #expect(mirror.cursorRow == height - 1, "the row clamps at the far edge")
        #expect(mirror.summary == Plan.summaryText(core: opening, cursor: mirror.cursor))
        for _ in 0..<(width + 2) { presenter.moveCursor(columns: -1, rows: 0) }
        for _ in 0..<(height + 2) { presenter.moveCursor(columns: 0, rows: -1) }
        #expect(mirror.cursor == ErosionPainterCell(column: 0, row: 0), "the cursor clamps at the near corner")

        // The shown epoch moves through erosion.show (presentation only), clamped to 0 … the epochs run.
        let epochs: Int = opening.play.report.epochs.count
        if epochs > 0 {
            let step: Int = mirror.shownEpoch > 0 ? -1 : 1
            let target: Int = mirror.epoch(moved: step)
            let shown: ActionResult = presenter.send("erosion.show", [Double(target)], port: shell.port)
            #expect(shown == .accepted, "\(shown.code)")
            try Access.describe(shell)
            #expect(mirror.shownEpoch == target)
            #expect(mirror.epochValue == "epoch \(target) of \(epochs)")
            let shownCore: Core = try Access.core(shell)
            #expect(mirror.summary == Plan.summaryText(core: shownCore, cursor: mirror.cursor))
        }
        #expect(mirror.epoch(moved: epochs + 10) == epochs, "the epoch clamps at the epochs run")
        #expect(mirror.epoch(moved: -(epochs + 10)) == 0, "the epoch clamps at 0")
        #expect(try Access.core(shell).play == opening.play, "the adjustables never change the play")
        #expect(presenter.feedbackLog.count == logBase, "the adjustables plan nothing")
        #expect(recorder.announcements.announced.isEmpty)
        #expect(recorder.haptics.played.isEmpty)
        #expect(try ErosionPainterTest.digest(shell) == digest, "the presentation never changes the digest")
        #expect(presenter.sound.auditionsPlayed == 0, "the sound off plays no audition")
        #expect(presenter.sound.voice == nil)
    }

    // MARK: The accessibility operations alone (SC-R02G2306-001; clarifications Q1, Q2)

    /// Level 1 (seed 0) is won with the accessibility operations alone, following its certified plan: the adjustable
    /// column and row steer the cursor (never announced, no haptic), then Raise, Lower, Spillway, Rain or Clear rain
    /// send one action each, then Run `erosion.run`, through the presenter; every step routes exactly
    /// `after(old:new:)` with the change's words; the sinks hold the plans' words and haptics in order; the last is the
    /// win outcome with a success haptic and 3 stars.
    @Test func levelOneWonWithTheAccessibilityOperations() async throws {
        let session: ExperienceSession = ExperienceSession()
        defer { session.close() }
        let shell: Access.Shell = try await Access.open(session, number: 1)
        let presenter: Presenter = shell.presenter
        let recorder: Access.Recorder = Access.record(presenter)
        let mirror: Mirror = presenter.mirror
        let logBase: Int = presenter.feedbackLog.count
        let opening: Core = try Access.core(shell)
        #expect(opening.levelNumber == 1)
        let plan: [Action] = try ErosionPainterTest.certifiedPlan(1)
        try #require(!plan.isEmpty, "level 1 has a certified plan")
        var expected: [Plan] = []

        for action in plan {
            if let cell = Access.cell(of: action) {
                Access.steerCursor(presenter, to: cell)
                try #require(mirror.cursor == cell, "the adjustable column and row reach \(cell.words)")
            }
            let logBefore: Int = presenter.feedbackLog.count
            let announcedBefore: Int = recorder.announcements.announced.count
            let playedBefore: Int = recorder.haptics.played.count
            let entry: (control: String, values: [Double]) = Access.operation(mirror, action)
            #expect(entry.control == ErosionPainterTest.control(action).control, "\(action)")
            #expect(entry.values == ErosionPainterTest.control(action).values, "\(action): \(entry.values)")
            let step: Plan = try Access.accepted(shell, recorder, entry.control, entry.values)
            let words: String = Access.changeWords(action) + " "
            #expect(step.text?.hasPrefix(words) == true, "\(step.text ?? "nil")")
            #expect(presenter.feedbackLog.count == logBefore + 1, "the steering plans nothing, the action one plan")
            #expect(recorder.announcements.announced.count == announcedBefore + 1, "only the action is announced")
            #expect(recorder.haptics.played.count == playedBefore + 1, "only the action plays a haptic")
            #expect(step.text?.hasSuffix(" left.") == true, "\(step.text ?? "nil")")
            #expect(step.text?.contains(" canyon cells on target, ") == true, "\(step.text ?? "nil")")
            #expect(step.kind == .state)
            #expect(step.haptic == .selection)
            expected.append(step)
        }
        let before: Core = try Access.core(shell)
        try #require(before.play.stage == .playing, "\(before.play.stage)")
        #expect(before.play.report.wins, "running now would win")
        #expect(expected.last?.text?.contains("running now would win") == true, "\(expected.last?.text ?? "nil")")
        let run: Plan = try Access.accepted(shell, recorder, "erosion.run", [])
        expected.append(run)

        let won: Core = try Access.core(shell)
        #expect(won.play.stage == .won, "\(won.play.stage)")
        let plans: [Plan] = Array(presenter.feedbackLog.dropFirst(logBase))
        #expect(plans == expected)
        #expect(plans.count == plan.count + 1, "every step is announced")
        let winText: String = plans.last?.text ?? ""
        #expect(winText.hasPrefix(Plan.wonText + " Level won spending "), "\(winText)")
        #expect(winText.hasSuffix(", 3 of 3 stars."), "the certified plan earns 3 stars: \(winText)")
        #expect(plans.last?.kind == .outcome)
        #expect(plans.last?.haptic == .success)
        #expect(plans.last?.trigger == "erosion.run")
        #expect(recorder.announcements.announced == Access.texts(expected))
        #expect(recorder.haptics.played == Access.haptics(expected), "\(recorder.haptics.played)")
        #expect(mirror.status == "Won")
        #expect(mirror.bestStars == 3, "Best: 3 of 3 stars")
        #expect(mirror.message == nil)
        #expect(presenter.sound.auditionsPlayed == 0, "the sound off plays no audition")
    }

    // MARK: A scripted sequence (SC-R02G2306-002; clarifications Q1, Q2)

    /// On level 1: showing an epoch (nothing routed); refusals — undo with nothing to undo, an epoch that is not whole,
    /// an epoch past the erosion, a level not open yet and an impossible date — each read in the plan's sentence with
    /// an error haptic; the failing run (outcome, warning, the failure explanation); the next certified action after it
    /// ("The play is over: …"); undo (state); a redo restoring the failure (outcome only); undo; then the next
    /// certified action, undo and redo (state, selection): the recorded announcements and haptics equal the plans
    /// exactly.
    @Test func scriptedSequenceAnnouncesExactlyThePlans() async throws {
        let failing: (setUp: [Action], next: Action?) = try Access.failingCase()
        let next: Action = try #require(failing.next, "a certified action follows the failing set-up")
        let session: ExperienceSession = ExperienceSession()
        defer { session.close() }
        let shell: Access.Shell = try await Access.open(session, number: 1)
        let presenter: Presenter = shell.presenter
        let recorder: Access.Recorder = Access.record(presenter)
        let opening: Core = try Access.core(shell)
        let nextEntry: (control: String, values: [Double]) = ErosionPainterTest.control(next)
        var expected: [Plan] = []
        let logBase: Int = presenter.feedbackLog.count

        // Showing an epoch routes nothing.
        let epochs: Int = opening.play.report.epochs.count
        recorder.clock.advance()
        let shown: ActionResult = presenter.send("erosion.show", [0], port: shell.port)
        #expect(shown == .accepted, "\(shown.code)")
        try Access.describe(shell)
        #expect(presenter.feedbackLog.count == logBase, "showing an epoch routes nothing")
        #expect(recorder.announcements.announced.isEmpty)
        #expect(recorder.haptics.played.isEmpty)

        // Refusals, each in the plan's sentence.
        let undo: (plan: Plan, code: String) = try Access.refused(shell, recorder, "play.undo", [])
        #expect(undo.code == "r02-g23.action", "\(undo.code)")
        #expect(undo.plan.text == Access.refusalSentences[1].text)
        expected.append(undo.plan)
        let whole: (plan: Plan, code: String) = try Access.refused(shell, recorder, "erosion.show", [0.5])
        #expect(whole.code == "r02-g23.not-whole", "\(whole.code)")
        #expect(whole.plan.text == "The column, row and epoch must be whole numbers.")
        expected.append(whole.plan)
        let outside: (plan: Plan, code: String) = try Access.refused(shell, recorder, "erosion.show",
                                                                     [Double(epochs + 5)])
        #expect(outside.code == "r02-g23.epoch", "\(outside.code)")
        #expect(outside.plan.text == "Only the epochs the erosion has run can be shown.")
        expected.append(outside.plan)
        if opening.progress.frontier == 1 {
            let locked: (plan: Plan, code: String) = try Access.refused(shell, recorder, "level.select", [2])
            #expect(locked.code == "r02-g23.locked", "\(locked.code)")
            #expect(locked.plan.text == "That level is not open yet.")
            expected.append(locked.plan)
        }
        let date: (plan: Plan, code: String) = try Access.refused(shell, recorder, "mode.daily", Access.impossibleDate)
        #expect(date.code == "r02-g23.date", "\(date.code)")
        #expect(date.plan.text == "That date cannot be used.")
        expected.append(date.plan)

        // The failing set-up, then the run.
        for action in failing.setUp {
            let entry: (control: String, values: [Double]) = ErosionPainterTest.control(action)
            expected.append(try Access.accepted(shell, recorder, entry.control, entry.values))
        }
        let failed: Plan = try Access.accepted(shell, recorder, "erosion.run", [])
        let failedCore: Core = try Access.core(shell)
        try #require(failedCore.play.stage == .failed, "\(failedCore.play.stage)")
        #expect(failed.kind == .outcome)
        #expect(failed.haptic == .warning)
        #expect(failed.text == (failedCore.failureExplanation?.text ?? ErosionPainterFailureExplanation.advice))
        expected.append(failed)
        let ended: (plan: Plan, code: String) = try Access.refused(shell, recorder, nextEntry.control,
                                                                   nextEntry.values)
        #expect(ended.code == "r02-g23.stage", "\(ended.code)")
        #expect(ended.plan.text == "The play is over: undo a failed run or go to the next level.")
        expected.append(ended.plan)
        let undone: Plan = try Access.accepted(shell, recorder, "play.undo", [])
        #expect(undone.kind == .state)
        #expect(undone.haptic == .selection)
        #expect(undone.text?.hasPrefix("Undone. ") == true, "\(undone.text ?? "nil")")
        expected.append(undone)
        let restored: Plan = try Access.accepted(shell, recorder, "play.redo", [])
        let restoredCore: Core = try Access.core(shell)
        #expect(restoredCore.play.stage == .failed, "the redo restores the failed run")
        #expect(restored.kind == .outcome, "a redo restoring a failure plans only the outcome")
        #expect(restored.haptic == .warning)
        expected.append(restored)
        expected.append(try Access.accepted(shell, recorder, "play.undo", []))

        // The next certified action, undo and redo.
        let set: Plan = try Access.accepted(shell, recorder, nextEntry.control, nextEntry.values)
        #expect(set.kind == .state)
        #expect(set.haptic == .selection)
        #expect(set.text?.hasPrefix(Access.changeWords(next) + " ") == true, "\(set.text ?? "nil")")
        expected.append(set)
        let back: Plan = try Access.accepted(shell, recorder, "play.undo", [])
        #expect(back.text?.hasPrefix("Undone. ") == true, "\(back.text ?? "nil")")
        expected.append(back)
        let redo: Plan = try Access.accepted(shell, recorder, "play.redo", [])
        #expect(redo.text?.hasPrefix("Redone. ") == true, "\(redo.text ?? "nil")")
        #expect(redo.haptic == .selection)
        expected.append(redo)

        let plans: [Plan] = Array(presenter.feedbackLog.dropFirst(logBase))
        #expect(plans == expected)
        #expect(recorder.announcements.announced == Access.texts(expected), "\(recorder.announcements.announced)")
        #expect(recorder.haptics.played == Access.haptics(expected), "\(recorder.haptics.played)")
    }

    /// A revealed hint is announced as `state` with its words and no haptic (clarification Q1): level 1's first hint
    /// at its opening; the searching line is not announced; a cursor move is not either.
    @Test func revealedHintIsAnnouncedAsState() async throws {
        let session: ExperienceSession = ExperienceSession()
        defer { session.close() }
        let shell: Access.Shell = try await Access.open(session, number: 1)
        let presenter: Presenter = shell.presenter
        let recorder: Access.Recorder = Access.record(presenter)
        let opening: Core = try Access.core(shell)
        let logBase: Int = presenter.feedbackLog.count
        recorder.clock.advance()
        try await ErosionPainterTeaching.pressHint(presenter)
        let text: String = try #require(presenter.mirror.hintText, "a hint is shown")
        #expect(text == ErosionPainterTeaching.expectedTexts(opening)[0], "\(text)")
        #expect(presenter.mirror.hintLevel == 1)
        let plans: [Plan] = Array(presenter.feedbackLog.dropFirst(logBase))
        #expect(plans == [Plan.hint(text: text)], "\(plans)")
        #expect(recorder.announcements.announced == [text])
        #expect(recorder.haptics.played.isEmpty, "a hint plays no haptic")
        #expect(!recorder.announcements.announced.contains(Presenter.searchingText))
        presenter.moveCursor(columns: 1, rows: 1)
        #expect(presenter.feedbackLog.count == logBase + 1, "a cursor move is not announced")
    }

    // MARK: Reduce Motion and Reduce Flashing frames (FR-R02G2306-004; SC-R02G2306-003)

    /// With Reduce Motion, Reduce Flashing or both, `u_motion` is 0 (without either it is 1), and two stills of the
    /// same won state at different frame times keep the eased lights at the won targets and are byte-identical once the
    /// fades settle (the water dashes, pool ripples, falling rain and weather held still at level-0).
    @Test func framesOfOneStateAreStill() async throws {
        let plan: [Action] = try ErosionPainterTest.certifiedPlan(1)
        let actions: [Action] = plan + [.run]
        let modes: [(motion: Bool, flashing: Bool)] = [(true, false), (false, true), (true, true)]
        for mode in modes {
            let what: String = "Reduce Motion \(mode.motion), Reduce Flashing \(mode.flashing)"
            let session: ExperienceSession = ExperienceSession()
            defer { session.close() }
            let shell: Access.Shell = try await Access.open(session, number: 1, reduceMotion: mode.motion,
                                                            reduceFlashing: mode.flashing)
            let presenter: Presenter = shell.presenter
            Access.quiet(presenter)
            #expect(presenter.reduceMotion == mode.motion)
            #expect(presenter.scene.reducedFlash == mode.flashing)
            #expect(presenter.lights.reducedFlash == mode.flashing)
            #expect(presenter.scene.motion == 0, "\(what): the dashes, ripples, rain and weather stand still")
            #expect(ErosionPainterTest.issue(shell, actions) == actions.count)
            let won: Core = try Access.core(shell)
            #expect(won.play.stage == .won, "\(what): \(won.play.stage)")
            let w: Int = Access.stillWidth
            let h: Int = Access.stillHeight
            let base: Double = 10
            // Two first stills let any light fade finish (0.5 s apart, beyond the 0.45 s fade).
            _ = try ErosionPainterTest.still(session, width: w, height: h, time: base)
            _ = try ErosionPainterTest.still(session, width: w, height: h, time: base + 0.5)
            let early: [UInt8] = try ErosionPainterTest.still(session, width: w, height: h, time: base + 0.75)
            let earlyLights: ErosionPainterLights = presenter.lights
            let late: [UInt8] = try ErosionPainterTest.still(session, width: w, height: h, time: base + 1.9)
            #expect(ErosionPainterTest.drawnPixels(early) > 0, "\(what): the still shows the board")
            #expect(presenter.lights == earlyLights, "\(what): the lights do not move")
            #expect(presenter.lights.isSettled, "\(what): the lights rest")
            #expect(presenter.lights.won == 1, "\(what): the won look rests at 1")
            #expect(presenter.lights.glow == ErosionPainterLights.glowWon, "\(what): the glow rests once won")
            #expect(presenter.scene.lights == presenter.lights, "\(what): the scene draws the presenter's lights")
            #expect(early == late, "\(what): stills at 0.75 s and 1.9 s are identical")
        }
        let plain: Presenter = Presenter(reduceMotion: false, reduceFlashing: false)
        #expect(plain.scene.motion == 1, "without Reduce Motion or Reduce Flashing the water moves")
    }

    // MARK: The won look under Reduce Flashing (FR-R02G2306-004; SC-R02G2306-003; clarification Q2)

    /// Under Reduce Flashing, in the shader path and in fallback mode, the drawn won level rises over at least 0.4 s
    /// of frame time after the winning run, sampled every 1/60 s: never falling, between 0 and 1 at first, 1 between
    /// 0.4 s and 0.5 s; the scene draws the presenter's lights; the fallback board is rebuilt about once per tenth of
    /// the level, never once per frame, and its pixels brighten.
    @Test func wonBrightensSlowlyUnderReduceFlashing() async throws {
        let plan: [Action] = try ErosionPainterTest.certifiedPlan(1)
        for broken in [false, true] {
            let what: String = broken ? "fallback" : "shader"
            let session: ExperienceSession = ExperienceSession()
            defer { session.close() }
            let configure: (Presenter) -> Void = { (presenter: Presenter) in
                if broken { presenter.breakBoardShader() }
            }
            let shell: Access.Shell = try await Access.open(session, number: 1, reduceFlashing: true,
                                                            configure: configure)
            let presenter: Presenter = shell.presenter
            Access.quiet(presenter)
            #expect((presenter.fallbackReason != nil) == broken, "\(what): \(presenter.fallbackReason ?? "nil")")
            #expect(ErosionPainterTest.issue(shell, plan) == plan.count)
            let playing: Core = try Access.core(shell)
            try #require(playing.play.stage != .won, "\(what): only the run wins")
            let w: Int = Access.stillWidth * 2
            let h: Int = Access.stillHeight * 2
            let base: Double = 10
            _ = try ErosionPainterTest.still(session, width: w, height: h, time: base - 1)
            _ = try ErosionPainterTest.still(session, width: w, height: h, time: base)
            #expect(presenter.lights.won == 0, "\(what): the won light rests at 0 while playing")
            #expect(presenter.scene.lights?.won == 0)

            let winning: ActionResult = shell.handle(control: "erosion.run", values: [])
            #expect(winning == .accepted, "\(what): \(winning.code)")
            let won: Core = try Access.core(shell)
            #expect(won.play.stage == .won, "\(what): \(won.play.stage)")

            let buildsBefore: Int = presenter.scene.boardBuilds
            let frame: Double = 1.0 / 60
            let steps: Int = 36
            var previous: Double = 0
            var reachedAt: Double?
            var first: [UInt8] = []
            var latest: [UInt8] = []
            for step in 1...steps {
                let offset: Double = Double(step) * frame
                let rgba: [UInt8] = try ErosionPainterTest.still(session, width: w, height: h, time: base + offset)
                if step == 1 { first = rgba }
                latest = rgba
                let level: Double = presenter.lights.won
                #expect(presenter.scene.lights?.won == level, "\(what): the scene draws the lights at \(offset) s")
                #expect(level >= previous, "\(what): the won level never falls: \(level) after \(previous)")
                if step == 1 { #expect(level > 0 && level < 1, "\(what): the brightening starts gradually: \(level)") }
                if reachedAt == nil && level >= 1 { reachedAt = offset }
                previous = level
            }
            let reached: Double = try #require(reachedAt, "\(what): the won level reaches 1 within 0.6 s")
            #expect(reached >= 0.4, "\(what): the won brightening takes at least 0.4 s: reached 1 at \(reached) s")
            #expect(reached <= 0.5, "\(what): the won brightening settles by 0.5 s: reached 1 at \(reached) s")
            #expect(presenter.lights.isSettled)
            let builds: Int = presenter.scene.boardBuilds - buildsBefore
            if broken {
                // The fallback board is rebuilt when the stage changes and each time the level crosses a tenth.
                #expect(builds >= 10, "\(what): the fallback follows the level by tenths: \(builds) builds")
                #expect(builds <= 12, "\(what): the fallback is not rebuilt every frame: \(builds) builds")
                let brightened: Int = ErosionPainterTest.differingPixels(latest, first)
                #expect(brightened > 0, "\(what): the fallback's water and outlets brighten: \(brightened) pixels")
            } else {
                #expect(presenter.scene.lights?.won == 1, "\(what): the scene draws the settled won level")
            }
            #expect(ErosionPainterTest.drawnPixels(latest) > 0, "\(what): the still shows the board")
            #expect((presenter.fallbackReason != nil) == broken)
        }
    }

    /// Under Reduce Flashing, adversarial flicker on drawn frames every 1/60 s — a change undone and redone every
    /// frame, then the shown epoch stepped between 0 and the epochs run every frame — crosses no eased level's half
    /// range (the glow, the won look and every glow shell) more than 3 times per second; the board itself changes with
    /// the actions, never by time.
    @Test func adversarialFlickerStaysBelowThreeCrossingsPerSecond() async throws {
        let plan: [Action] = try ErosionPainterTest.certifiedPlan(1)
        let change: Action = try #require(plan.first, "level 1 has a certified action")
        let session: ExperienceSession = ExperienceSession()
        defer { session.close() }
        let shell: Access.Shell = try await Access.open(session, number: 1, reduceFlashing: true)
        let presenter: Presenter = shell.presenter
        Access.quiet(presenter)
        let entry: (control: String, values: [Double]) = ErosionPainterTest.control(change)
        let epochs: Int = try Access.core(shell).play.report.epochs.count
        let frame: Double = 1.0 / 60
        let frames: Int = 45
        var time: Double = 10
        _ = try ErosionPainterTest.still(session, width: 48, height: 32, time: time)
        var captured: [ErosionPainterLights] = []
        for index in 0..<(2 * frames) {
            if index < frames {
                let control: String = index == 0 ? entry.control : (index % 2 == 1 ? "play.undo" : "play.redo")
                let values: [Double] = index == 0 ? entry.values : []
                let result: ActionResult = shell.handle(control: control, values: values)
                #expect(result == .accepted, "frame \(index) \(control): \(result.code)")
            } else {
                let epoch: Int = index % 2 == 0 ? 0 : epochs
                _ = shell.handle(control: "erosion.show", values: [Double(epoch)])
            }
            time += frame
            _ = try ErosionPainterTest.still(session, width: 48, height: 32, time: time)
            captured.append(presenter.lights)
        }
        var keySet: Set<ErosionPainterShellKey> = []
        for lights in captured {
            for key in lights.shells.keys { keySet.insert(key) }
        }
        let keys: [ErosionPainterShellKey] = Array(keySet).sorted { "\($0)" < "\($1)" }
        var samples: [[Double]] = []
        for lights in captured { samples.append(Access.sample(lights, keys: keys)) }
        let crossings: Double = ErosionPainterLights.maxHalfRangeCrossingsPerSecond(samples, frameRate: 60)
        #expect(crossings <= 3, "at most 3 half-range crossings per second under Reduce Flashing: \(crossings)")
        #expect(presenter.feedbackLog.isEmpty == false, "the flicker's actions are announced (rate-limited)")
    }

    /// The fallback's colour blend without a host: lists of equal length move each colour toward the won colour by the
    /// level, clamped to 0 … 1 (a non-finite level reads 0); lists of different lengths switch whole at 0.5. The won
    /// colours of level 1's won fallback board brighten only the water streaks, falls and outlet notches.
    @Test func fallbackWonColoursBlendClampAndSwitch() throws {
        typealias Scene = ErosionPainterBoardScene
        let off: [Vec4] = [Vec4(0, 0, 0, 1), Vec4(1, 0, 0, 1)]
        let on: [Vec4] = [Vec4(1, 1, 1, 1), Vec4(0, 1, 0, 1)]
        let quarter: [Vec4] = Scene.blendedColours(off: off, on: on, level: 0.25)
        #expect(quarter == [Vec4(0.25, 0.25, 0.25, 1), Vec4(0.75, 0.25, 0, 1)], "\(quarter)")
        #expect(Scene.blendedColours(off: off, on: on, level: 0) == off)
        #expect(Scene.blendedColours(off: off, on: on, level: 1) == on)
        #expect(Scene.blendedColours(off: off, on: on, level: -2) == off, "a level below 0 reads 0")
        #expect(Scene.blendedColours(off: off, on: on, level: 7) == on, "a level above 1 reads 1")
        #expect(Scene.blendedColours(off: off, on: on, level: .nan) == off, "a non-finite level reads 0")
        let single: [Vec4] = [Vec4(1, 1, 1, 1)]
        #expect(Scene.blendedColours(off: off, on: single, level: 0.49) == off, "different lengths: off below 0.5")
        #expect(Scene.blendedColours(off: off, on: single, level: 0.5) == single, "different lengths: on from 0.5")
        #expect(Scene.blendedColours(off: [], on: [], level: 0.3).isEmpty)

        let plan: [Action] = try ErosionPainterTest.certifiedPlan(1)
        let wonCore: Core = try ErosionPainterTest.coreAfter(1, plan + [.run])
        let part: ErosionPainterColouredMesh = ErosionPainterSceneGeometry.fallback(wonCore.snapshot(time: 0))
        let wonColours: [Vec4] = Scene.wonColours(part)
        try #require(wonColours.count == part.colours.count)
        var brightened: Int = 0
        for index in part.colours.indices where wonColours[index] != part.colours[index] {
            brightened += 1
            let code: Int = Int((part.mesh.uvs[index].x + 0.001).rounded(.down))
            #expect(Scene.streakCodes.contains(code) || code == Scene.outletCode, "vertex \(index): code \(code)")
            #expect(wonColours[index].x + wonColours[index].y + wonColours[index].z
                    >= part.colours[index].x + part.colours[index].y + part.colours[index].z,
                    "the won look only brightens")
        }
        #expect(brightened > 0, "the won fallback brightens its water and outlets")
    }

    // MARK: Sound (FR-R02G2306-006; SC-R02G2306-004; clarification Q3)

    /// The loop plays exactly when wanted, on screen and active, over all 8 combinations, and an audition plays only
    /// then; the sound off makes no player and no voice; each input turning off stops a playing loop and a sounding
    /// audition; a new player is made only for a different recipe or the toggle turning on.
    @Test func soundStateTable() throws {
        typealias Recipe = ErosionPainterSoundRecipe
        let opening: Core = try Core.opening(number: 1)
        let plan: [Action] = try ErosionPainterTest.certifiedPlan(1)
        let failing: (setUp: [Action], next: Action?) = try Access.failingCase()
        let wonCore: Core = try ErosionPainterTest.coreAfter(1, plan + [.run])
        let failedCore: Core = try ErosionPainterTest.coreAfter(1, failing.setUp + [.run])
        try #require(wonCore.play.stage == .won, "\(wonCore.play.stage)")
        try #require(failedCore.play.stage == .failed, "\(failedCore.play.stage)")
        let calm: AmbientLoopRecipe = Recipe.recipe(play: opening.play)
        let won: AmbientLoopRecipe = Recipe.recipe(play: wonCore.play)
        let failed: AmbientLoopRecipe = Recipe.recipe(play: failedCore.play)
        try #require(calm != won, "a won play sounds different")
        try #require(calm != failed, "a failed play sounds different")
        try #require(won != failed)
        let sample: ErosionPainterAudition = ErosionPainterAudition.of(column: 0, canChange: true)
        try #require(!sample.partials.isEmpty, "a cell's audition has tones")

        for combination in 0..<8 {
            let wanted: Bool = combination & 1 != 0
            let onScreen: Bool = combination & 2 != 0
            let active: Bool = combination & 4 != 0
            let factory: ErosionPainterA11yLoopFactory = ErosionPainterA11yLoopFactory()
            let sound: ErosionPainterSound = factory.sound(calm)
            sound.setOnScreen(onScreen)
            sound.setActive(active)
            sound.setWanted(wanted)
            let expected: Bool = wanted && onScreen && active
            #expect(sound.shouldPlay == expected, "combination \(combination)")
            #expect(sound.started == expected, "combination \(combination)")
            #expect(sound.playersMade == (expected ? 1 : 0), "combination \(combination)")
            let playing: Bool = factory.made.last?.isPlaying ?? false
            #expect(playing == expected, "combination \(combination)")
            let auditioned: Bool = sound.audition(sample)
            #expect(auditioned == expected, "combination \(combination)")
            #expect(sound.auditionsPlayed == (expected ? 1 : 0), "combination \(combination)")
            #expect(factory.voices.count == (expected ? 1 : 0), "a voice only when it may sound (\(combination))")
            if !wanted {
                #expect(factory.made.isEmpty, "sound off makes no player (combination \(combination))")
                #expect(sound.player == nil)
                #expect(sound.voice == nil)
            }
        }

        // Each input turning off stops a playing loop and the audition; turning back on plays the same player again.
        let toggles: ErosionPainterA11yLoopFactory = ErosionPainterA11yLoopFactory()
        let live: ErosionPainterSound = toggles.sound(calm)
        #expect(!live.wanted, "the sound is off by default")
        #expect(!live.onScreen, "the controls start off screen")
        #expect(live.active, "the scene starts active")
        live.setOnScreen(true)
        live.setWanted(true)
        #expect(live.started)
        #expect(live.audition(sample))
        #expect(live.lastAudition == sample)
        #expect(toggles.voices.first?.played == [sample])
        live.setActive(false)
        #expect(!live.started, "an inactive scene stops the loop")
        #expect(toggles.made.first?.isPlaying == false)
        #expect(toggles.voices.first?.stops == 1, "an inactive scene stops the audition")
        #expect(!live.audition(sample), "no audition while inactive")
        live.setActive(true)
        live.setOnScreen(false)
        #expect(!live.started, "controls off screen stop the loop")
        #expect(toggles.voices.first?.stops == 2)
        live.setOnScreen(true)
        live.setWanted(false)
        #expect(!live.started, "the sound off stops the loop")
        #expect(toggles.voices.first?.stops == 3)
        live.setWanted(true)
        #expect(live.started)
        #expect(live.playersMade == 1, "the same recipe keeps its player")
        #expect(live.auditionsPlayed == 1)
        #expect(!live.audition(ErosionPainterAudition(partials: [])), "silence plays nothing")
        #expect(live.auditionsPlayed == 1)

        // A failing play() changes nothing else.
        let failingLoops: ErosionPainterA11yLoopFactory = ErosionPainterA11yLoopFactory()
        failingLoops.succeeds = false
        let silent: ErosionPainterSound = failingLoops.sound(calm)
        silent.setOnScreen(true)
        silent.setWanted(true)
        #expect(!silent.started, "a failed play() is not started")
        #expect(silent.shouldPlay, "the choice stays on")

        // Rebuilds only when the recipe differs.
        let factory: ErosionPainterA11yLoopFactory = ErosionPainterA11yLoopFactory()
        let sound: ErosionPainterSound = factory.sound(calm)
        sound.setOnScreen(true)
        sound.setWanted(true)
        #expect(sound.playersMade == 1, "the toggle turning on makes the first player")
        for _ in 0..<30 { sound.offer(calm) }
        #expect(sound.playersMade == 1, "the same recipe offered again keeps the player")
        sound.offer(failed)
        #expect(sound.playersMade == 2, "a change of the stage makes a new player")
        if factory.made.count == 2 {
            #expect(!factory.made[0].isPlaying, "the old player stopped")
            #expect(factory.made[1].isPlaying)
        }
        sound.offer(won)
        #expect(sound.playersMade == 3, "a won play makes a new player")
        #expect(sound.playerRecipe == won)
        sound.setWanted(false)
        sound.offer(calm)
        #expect(sound.playersMade == 3, "an offer while off makes no player")
        #expect(sound.recipe == calm, "kept for the next start")
        sound.setWanted(true)
        #expect(sound.playersMade == 4, "the toggle turning on plays the latest recipe")
        #expect(factory.recipes == [calm, failed, won, calm])
    }

    /// The presenter's sound is off by default; with the sound off, with the controls off screen and with the scene
    /// inactive, a cursor move plays no audition and makes no player or voice, so no audio is touched; the recipe is
    /// offered at the first state and follows an accepted action; a cursor move is never announced.
    @Test func presenterAuditionSilentUnlessOnScreenActiveAndOn() throws {
        let presenter: Presenter = Presenter(reduceMotion: false, reduceFlashing: false)
        Access.quiet(presenter)
        let opening: Core = try Core.opening(number: 1)
        _ = presenter.describe(opening)
        presenter.controlsDisappeared()
        #expect(presenter.mirror.soundOn == false, "the sound is off by default")
        #expect(!presenter.sound.wanted)
        #expect(presenter.sound.recipe == Presenter.recipe(opening), "the first state offers its recipe")
        #expect(Presenter.recipe(opening) == ErosionPainterSoundRecipe.recipe(play: opening.play))

        presenter.moveCursor(columns: 1, rows: 0)
        #expect(presenter.sound.auditionsPlayed == 0, "the sound off: a cursor move plays no audition")
        presenter.setSound(on: true)
        #expect(presenter.mirror.soundOn)
        #expect(presenter.sound.wanted)
        #expect(!presenter.sound.shouldPlay, "the controls are not on screen")
        presenter.moveCursor(columns: 1, rows: 0)
        #expect(presenter.sound.auditionsPlayed == 0, "off screen: a cursor move plays no audition")
        presenter.sceneActive(false)
        presenter.controlsAppeared()
        #expect(!presenter.sound.shouldPlay, "an inactive scene keeps the sound silent")
        presenter.moveCursor(columns: 0, rows: 1)
        #expect(presenter.sound.auditionsPlayed == 0, "inactive: a cursor move plays no audition")
        presenter.controlsDisappeared()
        #expect(presenter.sound.recipe == Presenter.recipe(opening), "a cursor move keeps the recipe")

        // An accepted action re-offers the recipe of its play (kept while the loop cannot play).
        let plan: [Action] = try ErosionPainterTest.certifiedPlan(1)
        let change: Action = try #require(plan.first)
        var changed: Core = opening
        let result: ActionResult = changed.apply(ErosionPainterTest.experienceAction(change))
        #expect(result == .accepted, "\(result.code)")
        _ = presenter.describe(changed)
        #expect(presenter.sound.recipe == Presenter.recipe(changed), "the recipe follows the play")
        presenter.setSound(on: false)
        #expect(!presenter.mirror.soundOn)
        #expect(!presenter.sound.wanted)
        presenter.sceneActive(true)
        #expect(presenter.sound.auditionsPlayed == 0)
        #expect(presenter.sound.playersMade == 0, "no player was made")
        #expect(presenter.sound.player == nil, "the sound off never touches audio")
        #expect(presenter.sound.voice == nil)
        #expect(presenter.feedbackLog.count == 1, "only the action is announced; cursor moves are not")
    }

    /// With the sound on, on screen and active, every move of the cursor plays `ErosionPainterAudition.of(column:
    /// canChange:)` of the new cursor cell once (a move clamped at the corner plays none); a preview plays none; an
    /// accepted change of the cursor cell plays its audition once, a change elsewhere none; describing plays none; a
    /// won play's cells cannot change and beat; with the sound off again a further move plays nothing. (This test makes
    /// the presenter's real loop and one-shot players.)
    @Test func cursorMovesAndCellChangesPlayOneAuditionWhenTheSoundIsOn() throws {
        let presenter: Presenter = Presenter(reduceMotion: true, reduceFlashing: false)
        Access.quiet(presenter)
        let opening: Core = try Core.opening(number: 1)
        _ = presenter.describe(opening)
        presenter.setSound(on: true)
        presenter.controlsAppeared()
        presenter.sceneActive(true)
        #expect(presenter.sound.shouldPlay)
        #expect(presenter.sound.playersMade == 1, "the toggle turning on screen makes the loop's player")
        let mirror: Mirror = presenter.mirror

        // Cursor moves: one audition each, of the new cursor cell; a clamped move plays none.
        presenter.moveCursor(columns: -1, rows: 0)
        presenter.moveCursor(columns: 0, rows: -1)
        #expect(mirror.cursor == ErosionPainterCell(column: 0, row: 0))
        let clampedBase: Int = presenter.sound.auditionsPlayed
        presenter.moveCursor(columns: -1, rows: -1)
        #expect(presenter.sound.auditionsPlayed == clampedBase, "a move clamped at the corner plays none")
        let movedBase: Int = presenter.sound.auditionsPlayed
        presenter.moveCursor(columns: 1, rows: 0)
        #expect(presenter.sound.auditionsPlayed == movedBase + 1, "a cursor move plays one audition")
        let cell: ErosionPainterCell = mirror.cursor
        let expectedAudition: ErosionPainterAudition = ErosionPainterAudition.of(
            column: cell.column, canChange: ErosionPainterAudition.canChange(cell, play: opening.play))
        #expect(presenter.sound.lastAudition == expectedAudition)
        #expect(presenter.sound.lastAudition == presenter.cursorAudition)

        // A preview plays none.
        let afterMoves: Int = presenter.sound.auditionsPlayed
        mirror.preview = [.raise(cell)]
        #expect(presenter.sound.auditionsPlayed == afterMoves, "a preview plays no audition")
        mirror.preview = nil

        // An accepted change elsewhere plays none; a change of the cursor cell plays one audition.
        let certified: [Action] = try ErosionPainterTest.certifiedPlan(1)
        var routed: Int = 0
        var current: Core = opening
        var playedChange: Bool = false
        for (index, action) in certified.enumerated() where !playedChange {
            guard let target = Access.cell(of: action) else { continue }
            let later: Bool = index + 1 < certified.count
            if routed == 0 && later && mirror.cursor != target {
                // A change of another cell than the cursor's plays none.
                var next: Core = current
                let result: ActionResult = next.apply(ErosionPainterTest.experienceAction(action))
                #expect(result == .accepted, "\(result.code)")
                let before: Int = presenter.sound.auditionsPlayed
                _ = presenter.describe(next)
                routed += 1
                #expect(presenter.sound.auditionsPlayed == before, "a change off the cursor cell plays none")
                current = next
                continue
            }
            Access.steerCursor(presenter, to: target)
            var placed: Core = current
            let replay: ActionResult = placed.apply(ErosionPainterTest.experienceAction(action))
            #expect(replay == .accepted, "\(replay.code)")
            let steered: Int = presenter.sound.auditionsPlayed
            _ = presenter.describe(placed)
            routed += 1
            #expect(presenter.sound.auditionsPlayed == steered + 1, "a change of the cursor cell plays one audition")
            #expect(presenter.sound.lastAudition == Presenter.audition(cell: target, play: placed.play))
            _ = presenter.describe(placed)
            #expect(presenter.sound.auditionsPlayed == steered + 1, "describing plays no audition")
            playedChange = true
        }
        #expect(playedChange, "level 1's certified plan changes a cell")
        #expect(presenter.feedbackLog.count == routed, "only the accepted actions are announced")

        // A won play: no cell can change, so the audition beats 3 Hz above the tone.
        let wonCore: Core = try ErosionPainterTest.coreAfter(1, certified + [.run])
        let origin: ErosionPainterCell = ErosionPainterCell(column: 0, row: 0)
        let beating: ErosionPainterAudition = Presenter.audition(cell: origin, play: wonCore.play)
        #expect(!ErosionPainterAudition.canChange(origin, play: wonCore.play))
        #expect(beating.partials.count == 2)
        if beating.partials.count == 2 {
            let beat: Double = beating.partials[1].frequency - beating.partials[0].frequency
            #expect(Swift.abs(beat - ErosionPainterAudition.beatHertz) < 1e-9,
                    "the second partial beats 3 Hz above the tone: \(beat)")
        }

        presenter.setSound(on: false)
        presenter.controlsDisappeared()
        let silentCount: Int = presenter.sound.auditionsPlayed
        presenter.moveCursor(columns: 1, rows: 0)
        #expect(presenter.sound.auditionsPlayed == silentCount, "no audition once the sound is off")
        #expect(!presenter.sound.shouldPlay)
    }

    // MARK: Tier-safe presentation (FR-R02G2306-007, 008; SC-R02G2306-005; clarification Q2)

    /// The same scripted session (a refused undo, level 1's certified plan, undo, redo and the run, a frame drawn
    /// after each step) at level-0, level-1, level-2 and in the fallback gives equal feedback logs and equal sound
    /// decisions (the recipe the sound holds and the cursor's audition); afterwards a memory warning and a tier change
    /// reset no eased level, feedback log or sound state.
    @Test func feedbackLogsAreEqualAtEveryTierAndInTheFallback() async throws {
        var logs: [[Plan]] = []
        var recipes: [AmbientLoopRecipe] = []
        var auditions: [ErosionPainterAudition] = []
        let cases: [(tier: Int, broken: Bool)] = [(0, false), (1, false), (2, false), (0, true)]
        for entry in cases {
            let what: String = entry.broken ? "fallback" : "level-\(entry.tier)"
            let session: ExperienceSession = ExperienceSession()
            defer { session.close() }
            session.qualityPin = entry.tier
            let configure: (Presenter) -> Void = { (presenter: Presenter) in
                if entry.broken { presenter.breakBoardShader() }
            }
            let shell: Access.Shell = try await Access.open(session, number: 1, configure: configure)
            let presenter: Presenter = shell.presenter
            Access.quiet(presenter)
            #expect(shell.engine.qualityTier == entry.tier, "\(what)")
            #expect((presenter.fallbackReason != nil) == entry.broken, "\(what)")
            let logBase: Int = presenter.feedbackLog.count
            try Access.scriptedSession(session, shell)
            let log: [Plan] = Array(presenter.feedbackLog.dropFirst(logBase))
            #expect(log.count == (try ErosionPainterTest.certifiedPlan(1)).count + 4, "\(what): \(log.count) plans")
            #expect(log.first?.kind == .rejection, "\(what)")
            #expect(log.last?.kind == .outcome && log.last?.haptic == .success, "\(what): the run wins")
            logs.append(log)
            recipes.append(presenter.sound.recipe)
            auditions.append(presenter.cursorAudition)

            // A memory warning and a tier change reset nothing of the feedback, the lights or the sound.
            presenter.setSound(on: true)
            let lights: ErosionPainterLights = presenter.lights
            let feedback: [Plan] = presenter.feedbackLog
            let recipe: AmbientLoopRecipe = presenter.sound.recipe
            presenter.shedCaches()
            #expect(presenter.scene.liveObjectCount == 0, "\(what): the memory warning released the GPU objects")
            session.qualityPin = (entry.tier + 1) % ErosionPainterExperienceCore.qualityTiers
            #expect(presenter.lights == lights, "\(what): the eased levels stay")
            #expect(presenter.feedbackLog == feedback, "\(what): the feedback log stays")
            #expect(presenter.sound.recipe == recipe, "\(what): the sound's recipe stays")
            #expect(presenter.sound.wanted && presenter.mirror.soundOn, "\(what): the sound choice stays")
            try ErosionPainterTest.draw(session)
            #expect(presenter.feedbackLog == feedback, "\(what): a frame after the change routes nothing")
            #expect(presenter.lights.reducedFlash == lights.reducedFlash)
            presenter.setSound(on: false)
        }
        try #require(logs.count == cases.count)
        for index in 1..<logs.count {
            #expect(logs[index] == logs[0], "case \(index) gives the same feedback log as level-0")
            #expect(recipes[index] == recipes[0], "case \(index) holds the same ambient recipe as level-0")
            #expect(auditions[index] == auditions[0], "case \(index) gives the same audition as level-0")
        }
    }
}

private extension String {
    /// The string with its first character upper-cased (as the summary capitalises its sentences).
    var capitalizedForTest: String { prefix(1).uppercased() + dropFirst() }
}
#endif
