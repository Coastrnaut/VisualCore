// MyceliumArchitectAccessibilityTests — feature 516 (R02-G22-06) T-R02G2206-005 (FR-R02G2206-001 … 008;
// SC-R02G2206-001 … 005; clarifications Q1–Q4). On the simulator, through the one app's session host, ported from
// Binary Gardens' feature-506 tests. Recorded feedback: the presenter's route is an `ExperienceFeedback` with a
// `RecordingHapticSink`, a `RecordingAnnouncementSink`, a clock moved by hand (1 s before every action, beyond the
// haptic planner's 0.05 s and the announcement planner's 0.5 s) and VoiceOver reported running; the presenter's own
// `feedbackLog` holds every routed plan. Every expected text is built from `MyceliumArchitectFeedbackPlan`
// (`after(old:new:)`, `refused(code:)`, `refusalText(code:)`, `hint(text:)`, `summaryText(core:cursor:)`) on the cores
// captured before and after each step. The tests describe the current core after every action, so the presenter's
// latest core is the current one; describing the same core again routes nothing.
// Labels and values: the `.accessibilityLabel` / `.accessibilityValue` modifiers are not inspectable from a unit test
// (SwiftUI's accessibility tree), so the panel's source is read (`#filePath`): every control's modifier run up to its
// identifier carries a label and a value; the cursor's column and row, the direction and the shown pulse carry an
// adjustable action with the words of clarification Q4 ("column c of W, …", "row r of H, …", "direction <compass
// name>, d of 8", "pulse p of P"); Sound reads "on" or "off" and is a Toggle; the summary element reads the plan's
// words; no segmented picker. Every value the panel reads from the mirror is non-empty words once level 1 is
// described. The adjustable column and row clamp to the board, the direction cycles over the eight directions and the
// shown pulse moves through `growth.show` (presentation only, never announced). Level 1 (seed 0) is won with the
// accessibility operations alone, following its certified plan (the adjustable column and row steer the cursor, the
// adjustable direction the direction, then Nutrient, Blocker, Clear, Seed or Unseed, then Run); every step is
// announced as `after(old:new:)` and the win as an outcome with a success haptic and 3 stars. A scripted sequence on
// level 1 (a shown pulse, refusals of every reachable kind, a failed run, a refusal after it, undo, a redo restoring
// the failure, undo, the next certified action, undo and redo) and a revealed hint record exactly the plans' texts and
// haptics; every refusal reads the plan's sentence with an error haptic and the panel shows exactly that sentence.
// Frames: with Reduce Motion, Reduce Flashing or both, `u_motion` is 0, so two stills of the same won state at
// different frame times keep the eased lights at the won targets and are byte-identical. Under Reduce Flashing the won
// level brightens over at least 0.4 s of frame time (sampled at 1/60 s), in the shader path and in fallback mode
// (`breakBoardShader()` before setup; the fallback board is rebuilt per tenth of the level, not per frame, and its
// pixels brighten); `MyceliumArchitectBoardScene.blendedColours(off:on:level:)` and `wonColours(_:)` are checked
// without a host. Sound: the state table (wanted × on screen × active) uses a `MyceliumArchitectSound` with injected
// recording loops and voices; the presenter's own toggle off, off screen or inactive plays no audition and makes no
// player; one test turns the presenter's sound on screen (the shared ambient loop and one-shot players): a move of the
// cursor plays `MyceliumArchitectAudition.of(column:canChange:)` of the new cursor cell once, a clamped move and a
// preview none, an accepted change of the cursor cell once. Tiers: the same scripted session at level-0, level-1,
// level-2 and in the fallback gives equal feedback logs, and a tier change or a memory warning resets no eased level,
// feedback log or sound state. Explicit timestamps, synthetic data, explicit types, plain loops, no sleep (except the
// bounded hint-search poll of the teaching helpers), no wall-clock assertion; each test well under 10 s.
// Feature 517 (R02-G22-07) T-R02G2207-006: the Sound toggle's source now saves the choice (`saveSound(on: on)`, sending
// `settings.sound`); `setSound(on:)`, which these tests drive, stays the presenter's presentation-only path.
#if os(iOS)
import CoreGraphics
import Foundation
@testable import MyceliumArchitectCore
import Testing
@testable import MyceliumArchitectExperience
import VisualCoreAudioDSP
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreScenes
import VisualCoreSimulation
import VisualCoreUI

/// A clock the accessibility tests move by hand.
@MainActor
final class MyceliumArchitectA11yClock {
    /// The current time in seconds.
    var now: Double = 100

    /// Moves the clock forward by `seconds`.
    func advance(_ seconds: Double = 1) { now += seconds }
}

/// A loop player that records what it was asked; `play()` fails when `succeeds` is false.
@MainActor
final class MyceliumArchitectA11yLoop: MyceliumArchitectLoopPlaying {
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
final class MyceliumArchitectA11yVoice: MyceliumArchitectAuditionPlaying {
    /// Every audition played, oldest first.
    private(set) var played: [MyceliumArchitectAudition] = []
    /// How many times `stop()` was called.
    private(set) var stops: Int = 0

    /// A silent recording voice.
    init() {}

    /// Records `audition`; true when it has partials.
    @discardableResult
    func play(_ audition: MyceliumArchitectAudition) -> Bool {
        played.append(audition)
        return !audition.partials.isEmpty
    }

    /// Records a stop.
    func stop() { stops += 1 }
}

/// Makes fake loops and voices and keeps them.
@MainActor
final class MyceliumArchitectA11yLoopFactory {
    /// Whether the loops made from now on succeed in `play()`.
    var succeeds: Bool = true
    /// Every loop made, oldest first.
    private(set) var made: [MyceliumArchitectA11yLoop] = []
    /// The recipe of every loop made, oldest first.
    private(set) var recipes: [AmbientLoopRecipe] = []
    /// Every voice made, oldest first.
    private(set) var voices: [MyceliumArchitectA11yVoice] = []

    /// Makes and keeps one fake loop for `recipe`.
    func make(_ recipe: AmbientLoopRecipe) -> MyceliumArchitectA11yLoop {
        let loop: MyceliumArchitectA11yLoop = MyceliumArchitectA11yLoop(succeeds: succeeds)
        made.append(loop)
        recipes.append(recipe)
        return loop
    }

    /// Makes and keeps one fake voice.
    func makeVoice() -> MyceliumArchitectA11yVoice {
        let voice: MyceliumArchitectA11yVoice = MyceliumArchitectA11yVoice()
        voices.append(voice)
        return voice
    }

    /// A sound policy starting from `recipe` that makes its players and its voice here.
    func sound(_ recipe: AmbientLoopRecipe) -> MyceliumArchitectSound {
        let player: (AmbientLoopRecipe) -> any MyceliumArchitectLoopPlaying = { (next: AmbientLoopRecipe) in
            self.make(next)
        }
        let voice: () -> any MyceliumArchitectAuditionPlaying = { self.makeVoice() }
        return MyceliumArchitectSound(recipe: recipe, makePlayer: player, makeVoice: voice)
    }
}

/// Helpers of the accessibility tests.
@MainActor
enum MyceliumArchitectA11y {
    typealias Shell = MyceliumArchitectTest.Shell
    typealias Plan = MyceliumArchitectFeedbackPlan
    typealias Core = MyceliumArchitectExperienceCore
    typealias Presenter = MyceliumArchitectPresenter
    typealias Mirror = MyceliumArchitectMirror
    typealias Action = MyceliumArchitectAction

    /// A recording route on a presenter.
    struct Recorder {
        /// The haptics played, in order.
        let haptics: RecordingHapticSink
        /// The announcements posted, in order.
        let announcements: RecordingAnnouncementSink
        /// The clock of the route.
        let clock: MyceliumArchitectA11yClock
    }

    /// The still size of the frame tests (aspect 1.5, the open view's).
    nonisolated static let stillWidth: Int = 96
    nonisolated static let stillHeight: Int = 64
    /// The impossible day of the refusal script (2027 is not a leap year).
    nonisolated static let impossibleDate: [Double] = [2027, 2, 29]

    /// The controls of the panel by identifier name whose identifier is written literally: each needs a label and a
    /// value (clarification Q4). The tool buttons (built by `toolButton(_:title:name:)`) and the plain texts are read
    /// elsewhere.
    nonisolated static let controlNames: [String] = [
        "sound", "summary", "dismiss-tutorial", "hint", "place", "inspect-cursor", "inspect-none", "column-minus",
        "column-plus", "row-minus", "row-plus", "column", "row", "cell", "nutrient", "blocker", "clear",
        "direction-minus", "direction", "direction-plus", "seed", "unseed", "pulse-minus", "pulse", "pulse-plus", "run",
        "undo", "redo", "next-level", "reset-view", "campaign", "daily", "practice", "level-picker", "play-level",
    ]
    /// The adjustable elements (increment and decrement) with the value each reads and the operation it calls.
    nonisolated static let adjustables: [(name: String, value: String, call: String)] = [
        ("column", ".accessibilityValue(mirror.columnValue)", "adjust(direction, column: true)"),
        ("row", ".accessibilityValue(mirror.rowValue)", "adjust(direction, row: true)"),
        ("direction", ".accessibilityValue(mirror.directionValue)", "adjust(direction, compass: true)"),
        ("pulse", ".accessibilityValue(mirror.pulseValue)", "adjust(direction, pulse: true)"),
    ]

    /// The refusal codes of clarification Q1 with their sentences; any other code reads "That action is not available
    /// now.".
    nonisolated static let refusalSentences: [(code: String, text: String)] = [
        ("r02-g22.stage", "The play is over: undo a failed run or go to the next level."),
        ("r02-g22.action", "That cell or direction cannot be changed that way (off the board, not empty, not a site, a "
            + "limit reached, a starting seed or nothing to clear), or there is nothing to undo or redo."),
        ("r02-g22.budget", "No actions are left: run the growth or undo a change."),
        ("r02-g22.stale", "The play changed before the action arrived."),
        ("r02-g22.level", "The next level could not be made."),
        ("r02-g22.generation", "The next level could not be made."),
        ("r02-g22.locked", "That level is not open yet."),
        ("r02-g22.date", "That date cannot be used."),
        ("r02-g22.not-whole", "The column, row, direction and pulse must be whole numbers."),
        ("r02-g22.pulse", "Only the pulses the growth has run can be shown."),
        ("r02-g22.malformed", "That action is not available now."),
        ("action.out-of-range", "That action is not available now."),
    ]

    /// Opens level `number` (seed `number − 1`) at a 360 × 240-point view (one frame drawn, the full growth shown) and
    /// describes the opening so the presenter holds the latest core. `configure` runs on the presenter before setup.
    static func open(_ session: ExperienceSession, number: Int = 1, reduceMotion: Bool = false,
                     reduceFlashing: Bool = false,
                     configure: ((Presenter) -> Void)? = nil) async throws -> Shell {
        let shell: Shell = try await MyceliumArchitectTest.open(session, seed: UInt64(number - 1),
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
        let clock: MyceliumArchitectA11yClock = MyceliumArchitectA11yClock()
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
        try MyceliumArchitectTest.core(shell)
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
        case let .nutrient(cell): return "Nutrient placed at " + cell.words + "."
        case let .blocker(cell): return "Blocker placed at " + cell.words + "."
        case let .clear(cell): return "Cleared " + cell.words + "."
        case let .seed(direction): return "Filament seeded to the " + direction.words + "."
        case let .unseed(direction): return "Filament to the " + direction.words + " removed."
        case .run: return ""
        }
    }

    /// The cell an action acts on, or nil (seed, unseed, run).
    static func cell(of action: Action) -> MyceliumArchitectCell? {
        switch action {
        case let .nutrient(cell), let .blocker(cell), let .clear(cell): return cell
        case .seed, .unseed, .run: return nil
        }
    }

    /// The direction an action acts on, or nil.
    static func direction(of action: Action) -> MyceliumArchitectDirection? {
        switch action {
        case let .seed(direction), let .unseed(direction): return direction
        case .nutrient, .blocker, .clear, .run: return nil
        }
    }

    // MARK: The panel's operations (what each adjustable element's increment and decrement does)

    /// Steers the panel's cursor to `cell` with the adjustable column and row only (one step each). Returns the
    /// operations made.
    @discardableResult
    static func steerCursor(_ presenter: Presenter, to cell: MyceliumArchitectCell) -> Int {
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

    /// Steers the panel's direction to `direction` with the adjustable direction only (increments). Returns the
    /// operations made.
    @discardableResult
    static func steerDirection(_ mirror: Mirror, to direction: MyceliumArchitectDirection) -> Int {
        var operations: Int = 0
        for _ in 0..<8 {
            if mirror.selectedDirection == direction { break }
            mirror.direction = mirror.direction(moved: 1)
            operations += 1
        }
        return operations
    }

    /// What the accessibility operations send for the certified `action` (the cursor or direction already steered):
    /// the panel's Nutrient, Blocker or Clear on the cursor cell, Seed or Unseed on the selected direction, or Run.
    static func operation(_ mirror: Mirror, _ action: Action) -> (control: String, values: [Double]) {
        let cell: [Double] = [Double(mirror.cursorColumn), Double(mirror.cursorRow)]
        let direction: [Double] = [Double(mirror.selectedDirection.rawValue)]
        switch action {
        case .nutrient: return ("cell.nutrient", cell)
        case .blocker: return ("cell.blocker", cell)
        case .clear: return ("cell.clear", cell)
        case .seed: return ("root.seed", direction)
        case .unseed: return ("root.unseed", direction)
        case .run: return ("growth.run", [])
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
        let digest: String = try MyceliumArchitectTest.digest(shell)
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
        let after: String = try MyceliumArchitectTest.digest(shell)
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
        let setUp: [Action] = try #require(try MyceliumArchitectTeaching.failingSetUp(),
                                           "level 1 has a failing run")
        let plan: [Action] = try MyceliumArchitectTest.certifiedPlan(1)
        let next: Action? = plan.indices.contains(setUp.count) ? plan[setUp.count] : nil
        return (setUp, next)
    }

    // MARK: The panel's source

    /// The panel's source text (`Experience/MyceliumArchitectControls.swift`, beside this test's folder).
    static func panelSource() throws -> String {
        let tests: URL = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        let file: URL = tests.deletingLastPathComponent().appendingPathComponent("Experience")
            .appendingPathComponent("MyceliumArchitectControls.swift")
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
        for action in try MyceliumArchitectTest.certifiedPlan(1) { steps.append(MyceliumArchitectTest.control(action)) }
        steps.append(("play.undo", []))
        steps.append(("play.redo", []))
        steps.append(("growth.run", []))
        for step in steps {
            _ = presenter.send(step.control, step.values, port: shell.port)
            try MyceliumArchitectTest.draw(session)
            try describe(shell)
        }
    }
}

@MainActor
@Suite(.serialized) struct MyceliumArchitectAccessibilityTests {
    typealias Access = MyceliumArchitectA11y
    typealias Plan = MyceliumArchitectFeedbackPlan
    typealias Presenter = MyceliumArchitectPresenter
    typealias Core = MyceliumArchitectExperienceCore
    typealias Mirror = MyceliumArchitectMirror
    typealias Action = MyceliumArchitectAction

    // MARK: Labels, values and the summary element (FR-R02G2206-001, 005; SC-R02G2206-001; clarification Q4)

    /// The panel's source gives every control a label and a value before its identifier; the column, row, direction
    /// and shown pulse an adjustable action with the values of clarification Q4; Sound is a Toggle reading "on" or
    /// "off"; the summary element reads the mirror's summary; the panel keeps a 520-point readable width, lays its rows
    /// out as columns at accessibility text sizes and has no segmented picker; the new identifiers are listed once.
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
            "if compass { mirror.direction = mirror.direction(moved: step) }",
            "if pulse { send(\"growth.show\", [Double(mirror.pulse(moved: step))]) }",
            "presenter.moveCursor(columns: columns, rows: rows)",
            "Button(\"Column −\") { moveCursor(columns: -1, rows: 0) }",
            "Button(\"Row +\") { moveCursor(columns: 0, rows: 1) }",
            "Toggle(\"Sound\"",
            "if typeSize.isAccessibilitySize {",
            ".frame(maxWidth: Self.readableWidth, alignment: .leading)",
            ".onAppear { presenter?.controlsAppeared() }",
            ".onDisappear { presenter?.controlsDisappeared() }",
            "presenter?.sceneActive(phase == .active)",
            "toolButton(.nutrient, title: \"Nutrient tool\", name: \"tool-nutrient\")",
        ]
        for word in words {
            #expect(source.contains(word), "the panel's source holds \(word)")
        }
        #expect(!source.contains("HStack(spacing: 16)"), "every row wraps into a column at accessibility sizes")
        #expect(!source.contains(".pickerStyle(.segmented)"), "never a segmented picker")
        let sound: Substring? = Access.modifierRun("sound", in: source)
        #expect(sound?.contains("mirror.soundOn ? \"on\" : \"off\"") == true, "Sound reads on or off")
        // Since feature 517 (R02-G22-07) T-R02G2207-006 the toggle saves the choice through `settings.sound`.
        #expect(sound?.contains("saveSound(on: on)") == true, "the toggle saves the sound choice")
        let summary: Substring? = Access.modifierRun("summary", in: source)
        #expect(summary?.contains(".accessibilityValue(mirror.summary)") == true, "the summary reads the plan's words")
        #expect(MyceliumArchitectControls.readableWidth == 520)
        let names: [String] = MyceliumArchitectControls.identifierNames
        #expect(Set(names).count == names.count, "every identifier name is listed once")
        for name in ["column", "row", "summary", "sound"] {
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
        let level: MyceliumArchitectLevel = core.play.level
        let hintValue: String = mirror.hintLevel == 0 ? "none shown" : "level \(mirror.hintLevel) of 3"
        let orbitValue: String = mirror.orbited ? "orbited" : "authored"
        let soundValue: String = mirror.soundOn ? "on" : "off"
        let values: [String] = [mirror.summary, mirror.columnValue, mirror.rowValue, mirror.directionValue,
                                mirror.pulseValue, mirror.cellLabel, mirror.directionLabel, mirror.measureLabel,
                                mirror.actionsMadeLabel, mirror.nextLevelLabel, mirror.toolLabel, hintValue, orbitValue,
                                soundValue, mirror.status, mirror.goalLabel, mirror.targetLabel,
                                mirror.levelLabel(mirror.pickedLevel), mirror.terminalsLabel]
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
        let cell: MyceliumArchitectCell = mirror.cursor
        let words: String = level.cellDescription(cell, arrangement: core.play.arrangement, report: core.play.report)
        #expect(mirror.columnValue == "column \(cell.column + 1) of \(level.width), " + words, "\(mirror.columnValue)")
        #expect(mirror.rowValue == "row \(cell.row + 1) of \(level.height), " + words, "\(mirror.rowValue)")
        #expect(mirror.directionValue == "direction north, 1 of 8", "\(mirror.directionValue)")
        mirror.direction = 7
        #expect(mirror.directionValue == "direction north-west, 8 of 8", "\(mirror.directionValue)")
        #expect(mirror.direction(moved: 1) == 0, "the direction cycles")
        mirror.direction = 0
        #expect(mirror.direction(moved: -1) == 7, "the direction cycles backwards")
        #expect(mirror.pulseValue == "pulse \(core.shownPulse) of \(core.play.report.pulsesRun)",
                "\(mirror.pulseValue)")

        // The summary element (clarification Q4).
        let summary: String = Plan.summaryText(core: core, cursor: mirror.cursor)
        #expect(mirror.summary == summary, "\(mirror.summary)")
        #expect(presenter.summaryText == summary)
        #expect(mirror.summary.hasPrefix(Access.actionsLeftWords(core.play.actionsLeft).capitalizedForTest + ". "),
                "\(mirror.summary)")
        #expect(mirror.summary.contains(". Cursor: " + words + ". "), "\(mirror.summary)")
        #expect(mirror.summary.contains(". Shown: pulse \(core.shownPulse) of \(core.play.report.pulsesRun). "),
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
        }
        #expect(Mirror.previewReasonText(code: "r02-g22.budget") == "no actions are left: run the growth or undo a change",
                "a preview's refusal keeps its lower-case words")
        #expect(Plan.hint(text: "Place a nutrient").kind == .state)
        #expect(Plan.hint(text: "Place a nutrient").haptic == nil)
    }

    /// The adjustable column and row clamp to the board, the direction cycles and the shown pulse moves through
    /// `growth.show`, presentation only (no plan, no haptic, the play and the digest unchanged; the summary names the
    /// cursor cell and the shown pulse); with the sound off no audition plays.
    @Test func adjustablesChangeOnlyThePresentation() async throws {
        let session: ExperienceSession = ExperienceSession()
        defer { session.close() }
        let shell: Access.Shell = try await Access.open(session, number: 1)
        let presenter: Presenter = shell.presenter
        let recorder: Access.Recorder = Access.record(presenter)
        let mirror: Mirror = presenter.mirror
        let opening: Core = try Access.core(shell)
        let digest: String = try MyceliumArchitectTest.digest(shell)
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
        #expect(mirror.cursor == MyceliumArchitectCell(column: 0, row: 0), "the cursor clamps at the near corner")

        // The direction cycles over the eight directions.
        mirror.direction = mirror.direction(moved: -1)
        #expect(mirror.selectedDirection == .northWest)
        mirror.direction = mirror.direction(moved: 1)
        #expect(mirror.selectedDirection == .north)

        // The shown pulse moves through growth.show (presentation only).
        let pulses: Int = opening.play.report.pulsesRun
        if pulses > 0 {
            let step: Int = mirror.shownPulse > 0 ? -1 : 1
            let target: Int = mirror.pulse(moved: step)
            let shown: ActionResult = presenter.send("growth.show", [Double(target)], port: shell.port)
            #expect(shown == .accepted, "\(shown.code)")
            try Access.describe(shell)
            #expect(mirror.shownPulse == target)
            #expect(mirror.pulseValue == "pulse \(target) of \(pulses)")
            let shownCore: Core = try Access.core(shell)
            #expect(mirror.summary == Plan.summaryText(core: shownCore, cursor: mirror.cursor))
        }
        #expect(try Access.core(shell).play == opening.play, "the adjustables never change the play")
        #expect(presenter.feedbackLog.count == logBase, "the adjustables plan nothing")
        #expect(recorder.announcements.announced.isEmpty)
        #expect(recorder.haptics.played.isEmpty)
        #expect(try MyceliumArchitectTest.digest(shell) == digest, "the presentation never changes the digest")
        #expect(presenter.sound.auditionsPlayed == 0, "the sound off plays no audition")
        #expect(presenter.sound.voice == nil)
    }

    // MARK: The accessibility operations alone (SC-R02G2206-001; clarifications Q1, Q2)

    /// Level 1 (seed 0) is won with the accessibility operations alone, following its certified plan: the adjustable
    /// column and row steer the cursor and the adjustable direction the direction (never announced, no haptic), then
    /// Nutrient, Blocker, Clear, Seed or Unseed send one action each, then Run `growth.run`, through the presenter;
    /// every step routes exactly `after(old:new:)` with the change's words; the sinks hold the plans' words and haptics
    /// in order; the last is the win outcome with a success haptic and 3 stars.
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
        let plan: [Action] = try MyceliumArchitectTest.certifiedPlan(1)
        try #require(!plan.isEmpty, "level 1 has a certified plan")
        var expected: [Plan] = []

        for action in plan {
            if let cell = Access.cell(of: action) {
                Access.steerCursor(presenter, to: cell)
                try #require(mirror.cursor == cell, "the adjustable column and row reach \(cell.words)")
            }
            if let direction = Access.direction(of: action) {
                Access.steerDirection(mirror, to: direction)
                try #require(mirror.selectedDirection == direction, "the adjustable direction reaches \(direction)")
            }
            let logBefore: Int = presenter.feedbackLog.count
            let announcedBefore: Int = recorder.announcements.announced.count
            let playedBefore: Int = recorder.haptics.played.count
            let entry: (control: String, values: [Double]) = Access.operation(mirror, action)
            #expect(entry.control == MyceliumArchitectTest.control(action).control, "\(action)")
            #expect(entry.values == MyceliumArchitectTest.control(action).values, "\(action): \(entry.values)")
            let step: Plan = try Access.accepted(shell, recorder, entry.control, entry.values)
            let words: String = Access.changeWords(action) + " "
            #expect(step.text?.hasPrefix(words) == true, "\(step.text ?? "nil")")
            #expect(presenter.feedbackLog.count == logBefore + 1, "the steering plans nothing, the action one plan")
            #expect(recorder.announcements.announced.count == announcedBefore + 1, "only the action is announced")
            #expect(recorder.haptics.played.count == playedBefore + 1, "only the action plays a haptic")
            #expect(step.text?.hasSuffix(" left.") == true, "\(step.text ?? "nil")")
            #expect(step.kind == .state)
            #expect(step.haptic == .selection)
            expected.append(step)
        }
        let before: Core = try Access.core(shell)
        try #require(before.play.stage == .playing, "\(before.play.stage)")
        #expect(before.play.report.wins, "running now would win")
        #expect(expected.last?.text?.contains("running now would win") == true, "\(expected.last?.text ?? "nil")")
        let run: Plan = try Access.accepted(shell, recorder, "growth.run", [])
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
        #expect(plans.last?.trigger == "growth.run")
        #expect(recorder.announcements.announced == Access.texts(expected))
        #expect(recorder.haptics.played == Access.haptics(expected), "\(recorder.haptics.played)")
        #expect(mirror.status == "Won")
        #expect(mirror.bestStars == 3, "Best: 3 of 3 stars")
        #expect(mirror.message == nil)
        #expect(presenter.sound.auditionsPlayed == 0, "the sound off plays no audition")
    }

    // MARK: A scripted sequence (SC-R02G2206-002; clarifications Q1, Q2)

    /// On level 1: showing a pulse (nothing routed); refusals — undo with nothing to undo, a pulse that is not whole, a
    /// pulse past the growth, a level not open yet and an impossible date — each read in the plan's sentence with an
    /// error haptic; the failing run (outcome, warning, the failure explanation); the next certified action after it
    /// ("The play is over: …"); undo (state); a redo restoring the failure (outcome only); undo; then the next certified
    /// action, undo and redo (state, selection): the recorded announcements and haptics equal the plans exactly.
    @Test func scriptedSequenceAnnouncesExactlyThePlans() async throws {
        let failing: (setUp: [Action], next: Action?) = try Access.failingCase()
        let next: Action = try #require(failing.next, "a certified action follows the failing set-up")
        let session: ExperienceSession = ExperienceSession()
        defer { session.close() }
        let shell: Access.Shell = try await Access.open(session, number: 1)
        let presenter: Presenter = shell.presenter
        let recorder: Access.Recorder = Access.record(presenter)
        let opening: Core = try Access.core(shell)
        let nextEntry: (control: String, values: [Double]) = MyceliumArchitectTest.control(next)
        var expected: [Plan] = []
        let logBase: Int = presenter.feedbackLog.count

        // Showing a pulse routes nothing.
        let pulses: Int = opening.play.report.pulsesRun
        recorder.clock.advance()
        let shown: ActionResult = presenter.send("growth.show", [0], port: shell.port)
        #expect(shown == .accepted, "\(shown.code)")
        try Access.describe(shell)
        #expect(presenter.feedbackLog.count == logBase, "showing a pulse routes nothing")
        #expect(recorder.announcements.announced.isEmpty)
        #expect(recorder.haptics.played.isEmpty)

        // Refusals, each in the plan's sentence.
        let undo: (plan: Plan, code: String) = try Access.refused(shell, recorder, "play.undo", [])
        #expect(undo.code == "r02-g22.action", "\(undo.code)")
        #expect(undo.plan.text == Access.refusalSentences[1].text)
        expected.append(undo.plan)
        let whole: (plan: Plan, code: String) = try Access.refused(shell, recorder, "growth.show", [0.5])
        #expect(whole.code == "r02-g22.not-whole", "\(whole.code)")
        #expect(whole.plan.text == "The column, row, direction and pulse must be whole numbers.")
        expected.append(whole.plan)
        let outside: (plan: Plan, code: String) = try Access.refused(shell, recorder, "growth.show",
                                                                     [Double(pulses + 5)])
        #expect(outside.code == "r02-g22.pulse", "\(outside.code)")
        #expect(outside.plan.text == "Only the pulses the growth has run can be shown.")
        expected.append(outside.plan)
        if opening.progress.frontier == 1 {
            let locked: (plan: Plan, code: String) = try Access.refused(shell, recorder, "level.select", [2])
            #expect(locked.code == "r02-g22.locked", "\(locked.code)")
            #expect(locked.plan.text == "That level is not open yet.")
            expected.append(locked.plan)
        }
        let date: (plan: Plan, code: String) = try Access.refused(shell, recorder, "mode.daily", Access.impossibleDate)
        #expect(date.code == "r02-g22.date", "\(date.code)")
        #expect(date.plan.text == "That date cannot be used.")
        expected.append(date.plan)

        // The failing set-up, then the run.
        for action in failing.setUp {
            let entry: (control: String, values: [Double]) = MyceliumArchitectTest.control(action)
            expected.append(try Access.accepted(shell, recorder, entry.control, entry.values))
        }
        let failed: Plan = try Access.accepted(shell, recorder, "growth.run", [])
        let failedCore: Core = try Access.core(shell)
        try #require(failedCore.play.stage == .failed, "\(failedCore.play.stage)")
        #expect(failed.kind == .outcome)
        #expect(failed.haptic == .warning)
        #expect(failed.text == (failedCore.failureExplanation?.text ?? MyceliumArchitectFailureExplanation.advice))
        expected.append(failed)
        let ended: (plan: Plan, code: String) = try Access.refused(shell, recorder, nextEntry.control,
                                                                   nextEntry.values)
        #expect(ended.code == "r02-g22.stage", "\(ended.code)")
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
        try await MyceliumArchitectTeaching.pressHint(presenter)
        let text: String = try #require(presenter.mirror.hintText, "a hint is shown")
        #expect(text == MyceliumArchitectTeaching.expectedTexts(opening)[0], "\(text)")
        #expect(presenter.mirror.hintLevel == 1)
        let plans: [Plan] = Array(presenter.feedbackLog.dropFirst(logBase))
        #expect(plans == [Plan.hint(text: text)], "\(plans)")
        #expect(recorder.announcements.announced == [text])
        #expect(recorder.haptics.played.isEmpty, "a hint plays no haptic")
        #expect(!recorder.announcements.announced.contains(Presenter.searchingText))
        presenter.moveCursor(columns: 1, rows: 1)
        #expect(presenter.feedbackLog.count == logBase + 1, "a cursor move is not announced")
    }

    // MARK: Reduce Motion and Reduce Flashing frames (FR-R02G2206-004; SC-R02G2206-003)

    /// With Reduce Motion, Reduce Flashing or both, `u_motion` is 0 (without either it is 1), and two stills of the
    /// same won state at different frame times keep the eased lights at the won targets and are byte-identical once the
    /// fades settle (the vein pulses, ripples, fuzz and spores held still at level-0).
    @Test func framesOfOneStateAreStill() async throws {
        let plan: [Action] = try MyceliumArchitectTest.certifiedPlan(1)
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
            #expect(presenter.scene.motion == 0, "\(what): the veins, ripples, fuzz and spores stand still")
            #expect(MyceliumArchitectTest.issue(shell, actions) == actions.count)
            let won: Core = try Access.core(shell)
            #expect(won.play.stage == .won, "\(what): \(won.play.stage)")
            let w: Int = Access.stillWidth
            let h: Int = Access.stillHeight
            let base: Double = 10
            // Two first stills let any light fade finish (0.5 s apart, beyond the 0.45 s fade).
            _ = try MyceliumArchitectTest.still(session, width: w, height: h, time: base)
            _ = try MyceliumArchitectTest.still(session, width: w, height: h, time: base + 0.5)
            let early: [UInt8] = try MyceliumArchitectTest.still(session, width: w, height: h, time: base + 0.75)
            let earlyLights: MyceliumArchitectLights = presenter.lights
            let late: [UInt8] = try MyceliumArchitectTest.still(session, width: w, height: h, time: base + 1.9)
            #expect(MyceliumArchitectTest.drawnPixels(early) > 0, "\(what): the still shows the board")
            #expect(presenter.lights == earlyLights, "\(what): the lights do not move")
            #expect(presenter.lights.isSettled, "\(what): the lights rest")
            #expect(presenter.lights.won == 1, "\(what): the won look rests at 1")
            #expect(presenter.lights.glow == MyceliumArchitectLights.glowWon, "\(what): the glow rests once won")
            #expect(presenter.scene.lights == presenter.lights, "\(what): the scene draws the presenter's lights")
            #expect(early == late, "\(what): stills at 0.75 s and 1.9 s are identical")
        }
        let plain: Presenter = Presenter(reduceMotion: false, reduceFlashing: false)
        #expect(plain.scene.motion == 1, "without Reduce Motion or Reduce Flashing the veins pulse")
    }

    // MARK: The won look under Reduce Flashing (FR-R02G2206-004; SC-R02G2206-003; clarification Q2)

    /// Under Reduce Flashing, in the shader path and in fallback mode, the drawn won level rises over at least 0.4 s
    /// of frame time after the winning run, sampled every 1/60 s: never falling, between 0 and 1 at first, 1 between
    /// 0.4 s and 0.5 s; the scene draws the presenter's lights; the fallback board is rebuilt about once per tenth of
    /// the level, never once per frame, and its pixels brighten.
    @Test func wonBrightensSlowlyUnderReduceFlashing() async throws {
        let plan: [Action] = try MyceliumArchitectTest.certifiedPlan(1)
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
            #expect(MyceliumArchitectTest.issue(shell, plan) == plan.count)
            let playing: Core = try Access.core(shell)
            try #require(playing.play.stage != .won, "\(what): only the run wins")
            let w: Int = Access.stillWidth * 2
            let h: Int = Access.stillHeight * 2
            let base: Double = 10
            _ = try MyceliumArchitectTest.still(session, width: w, height: h, time: base - 1)
            _ = try MyceliumArchitectTest.still(session, width: w, height: h, time: base)
            #expect(presenter.lights.won == 0, "\(what): the won light rests at 0 while playing")
            #expect(presenter.scene.lights?.won == 0)

            let winning: ActionResult = shell.handle(control: "growth.run", values: [])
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
                let rgba: [UInt8] = try MyceliumArchitectTest.still(session, width: w, height: h, time: base + offset)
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
                let brightened: Int = MyceliumArchitectTest.differingPixels(latest, first)
                #expect(brightened > 0, "\(what): the fallback's veins and caps brighten: \(brightened) pixels")
            } else {
                #expect(presenter.scene.lights?.won == 1, "\(what): the scene draws the settled won level")
            }
            #expect(MyceliumArchitectTest.drawnPixels(latest) > 0, "\(what): the still shows the board")
            #expect((presenter.fallbackReason != nil) == broken)
        }
    }

    /// The fallback's colour blend without a host: lists of equal length move each colour toward the won colour by the
    /// level, clamped to 0 … 1 (a non-finite level reads 0); lists of different lengths switch whole at 0.5. The won
    /// colours of level 1's won fallback board brighten only veins and luminous caps.
    @Test func fallbackWonColoursBlendClampAndSwitch() throws {
        typealias Scene = MyceliumArchitectBoardScene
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

        let plan: [Action] = try MyceliumArchitectTest.certifiedPlan(1)
        let wonCore: Core = try MyceliumArchitectTest.coreAfter(1, plan + [.run])
        let part: MyceliumArchitectColouredMesh = MyceliumArchitectSceneGeometry.fallback(wonCore.snapshot(time: 0))
        let wonColours: [Vec4] = Scene.wonColours(part)
        try #require(wonColours.count == part.colours.count)
        var brightened: Int = 0
        for index in part.colours.indices where wonColours[index] != part.colours[index] {
            brightened += 1
            let code: Int = Int((part.mesh.uvs[index].x + 0.001).rounded(.down))
            #expect(code == Scene.veinCode || Scene.luminousCodes.contains(code), "vertex \(index): code \(code)")
            #expect(wonColours[index].x >= part.colours[index].x && wonColours[index].y >= part.colours[index].y
                    && wonColours[index].z >= part.colours[index].z, "the won look only brightens")
        }
        #expect(brightened > 0, "the won fallback brightens its veins and caps")
    }

    // MARK: Sound (FR-R02G2206-006; SC-R02G2206-004; clarification Q3)

    /// The loop plays exactly when wanted, on screen and active, over all 8 combinations, and an audition plays only
    /// then; the sound off makes no player and no voice; each input turning off stops a playing loop and a sounding
    /// audition; a new player is made only for a different recipe or the toggle turning on.
    @Test func soundStateTable() throws {
        typealias Recipe = MyceliumArchitectSoundRecipe
        let opening: Core = try Core.opening(number: 1)
        let plan: [Action] = try MyceliumArchitectTest.certifiedPlan(1)
        let failing: (setUp: [Action], next: Action?) = try Access.failingCase()
        let wonCore: Core = try MyceliumArchitectTest.coreAfter(1, plan + [.run])
        let failedCore: Core = try MyceliumArchitectTest.coreAfter(1, failing.setUp + [.run])
        try #require(wonCore.play.stage == .won, "\(wonCore.play.stage)")
        try #require(failedCore.play.stage == .failed, "\(failedCore.play.stage)")
        let calm: AmbientLoopRecipe = Recipe.recipe(play: opening.play)
        let won: AmbientLoopRecipe = Recipe.recipe(play: wonCore.play)
        let failed: AmbientLoopRecipe = Recipe.recipe(play: failedCore.play)
        try #require(calm != won, "a won play sounds different")
        try #require(calm != failed, "a failed play sounds different")
        try #require(won != failed)
        let sample: MyceliumArchitectAudition = MyceliumArchitectAudition.of(column: 0, canChange: true)
        try #require(!sample.partials.isEmpty, "a cell's audition has tones")

        for combination in 0..<8 {
            let wanted: Bool = combination & 1 != 0
            let onScreen: Bool = combination & 2 != 0
            let active: Bool = combination & 4 != 0
            let factory: MyceliumArchitectA11yLoopFactory = MyceliumArchitectA11yLoopFactory()
            let sound: MyceliumArchitectSound = factory.sound(calm)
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
        let toggles: MyceliumArchitectA11yLoopFactory = MyceliumArchitectA11yLoopFactory()
        let live: MyceliumArchitectSound = toggles.sound(calm)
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
        #expect(!live.audition(MyceliumArchitectAudition(partials: [])), "silence plays nothing")
        #expect(live.auditionsPlayed == 1)

        // A failing play() changes nothing else.
        let failingLoops: MyceliumArchitectA11yLoopFactory = MyceliumArchitectA11yLoopFactory()
        failingLoops.succeeds = false
        let silent: MyceliumArchitectSound = failingLoops.sound(calm)
        silent.setOnScreen(true)
        silent.setWanted(true)
        #expect(!silent.started, "a failed play() is not started")
        #expect(silent.shouldPlay, "the choice stays on")

        // Rebuilds only when the recipe differs.
        let factory: MyceliumArchitectA11yLoopFactory = MyceliumArchitectA11yLoopFactory()
        let sound: MyceliumArchitectSound = factory.sound(calm)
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
        #expect(Presenter.recipe(opening) == MyceliumArchitectSoundRecipe.recipe(play: opening.play))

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
        let plan: [Action] = try MyceliumArchitectTest.certifiedPlan(1)
        let change: Action = try #require(plan.first)
        var changed: Core = opening
        let result: ActionResult = changed.apply(MyceliumArchitectTest.experienceAction(change))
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

    /// With the sound on, on screen and active, every move of the cursor plays `MyceliumArchitectAudition.of(column:
    /// canChange:)` of the new cursor cell once (a move clamped at the edge plays none); a preview plays none; an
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
        let clampedBase: Int = presenter.sound.auditionsPlayed
        presenter.moveCursor(columns: -1, rows: 0)
        #expect(mirror.cursorColumn == 0)
        if mirror.cursorColumn == 0 && mirror.cursorRow == 0 {
            presenter.moveCursor(columns: -1, rows: -1)
            #expect(presenter.sound.auditionsPlayed == clampedBase, "a move clamped at the corner plays none")
        }
        let movedBase: Int = presenter.sound.auditionsPlayed
        presenter.moveCursor(columns: 1, rows: 0)
        #expect(presenter.sound.auditionsPlayed == movedBase + 1, "a cursor move plays one audition")
        let cell: MyceliumArchitectCell = mirror.cursor
        let expectedAudition: MyceliumArchitectAudition = MyceliumArchitectAudition.of(
            column: cell.column, canChange: MyceliumArchitectAudition.canChange(cell, play: opening.play))
        #expect(presenter.sound.lastAudition == expectedAudition)
        #expect(presenter.sound.lastAudition == presenter.cursorAudition)

        // A preview plays none.
        let afterMoves: Int = presenter.sound.auditionsPlayed
        mirror.preview = .nutrient(cell)
        #expect(presenter.sound.auditionsPlayed == afterMoves, "a preview plays no audition")
        mirror.preview = nil

        // An accepted change of the cursor cell plays one audition; a change elsewhere none.
        // Level 1's certified plan is a single seed, so the cell change is the puzzle's first legal nutrient
        // placement (feature 516).
        let certified: [Action] = try MyceliumArchitectTest.certifiedPlan(1)
        let puzzle: MyceliumArchitectPuzzle = MyceliumArchitectPuzzle(level: opening.play.level)
        var plan: [Action] = []
        for move in puzzle.moves(in: puzzle.initialState) {
            if case .nutrient = move {
                plan = [move]
                break
            }
        }
        var routed: Int = 0
        var firstCell: Int?
        for (index, action) in plan.enumerated() where Access.cell(of: action) != nil && firstCell == nil {
            firstCell = index
        }
        if let index = firstCell, let target = Access.cell(of: plan[index]) {
            var current: Core = opening
            for prior in plan.prefix(index) {
                let result: ActionResult = current.apply(MyceliumArchitectTest.experienceAction(prior))
                #expect(result == .accepted, "\(result.code)")
            }
            if index > 0 {
                // Changes before it, with the cursor on another cell than any of theirs, play none.
                _ = presenter.describe(current)
                routed += 1
            }
            #expect(presenter.sound.auditionsPlayed == afterMoves, "earlier changes off the cursor play none")
            Access.steerCursor(presenter, to: target)
            let steered: Int = presenter.sound.auditionsPlayed
            var placed: Core = current
            let result: ActionResult = placed.apply(MyceliumArchitectTest.experienceAction(plan[index]))
            #expect(result == .accepted, "\(result.code)")
            _ = presenter.describe(placed)
            routed += 1
            #expect(presenter.sound.auditionsPlayed == steered + 1, "a change of the cursor cell plays one audition")
            #expect(presenter.sound.lastAudition == Presenter.audition(cell: target, play: placed.play))
            _ = presenter.describe(placed)
            #expect(presenter.sound.auditionsPlayed == steered + 1, "describing plays no audition")
        } else {
            Issue.record("level 1's certified plan has no cell action")
        }
        #expect(presenter.feedbackLog.count == routed, "only the accepted actions are announced")

        // A won play: no cell can change, so the audition beats 3 Hz above the tone.
        let wonCore: Core = try MyceliumArchitectTest.coreAfter(1, certified + [.run])
        let beating: MyceliumArchitectAudition = Presenter.audition(cell: wonCore.play.level.root, play: wonCore.play)
        #expect(!MyceliumArchitectAudition.canChange(wonCore.play.level.root, play: wonCore.play))
        #expect(beating.partials.count == 2)
        if beating.partials.count == 2 {
            let beat: Double = beating.partials[1].frequency - beating.partials[0].frequency
            #expect(Swift.abs(beat - MyceliumArchitectAudition.beatHertz) < 1e-9,
                    "the second partial beats 3 Hz above the tone: \(beat)")
        }

        presenter.setSound(on: false)
        presenter.controlsDisappeared()
        let silentCount: Int = presenter.sound.auditionsPlayed
        presenter.moveCursor(columns: 1, rows: 0)
        #expect(presenter.sound.auditionsPlayed == silentCount, "no audition once the sound is off")
        #expect(!presenter.sound.shouldPlay)
    }

    // MARK: Tier-safe presentation (FR-R02G2206-007, 008; SC-R02G2206-005; clarification Q2)

    /// The same scripted session (a refused undo, level 1's certified plan, undo, redo and the run, a frame drawn
    /// after each step) at level-0, level-1, level-2 and in the fallback gives equal feedback logs; afterwards a
    /// memory warning and a tier change reset no eased level, feedback log or sound state.
    @Test func feedbackLogsAreEqualAtEveryTierAndInTheFallback() async throws {
        var logs: [[Plan]] = []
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
            #expect(log.count == (try MyceliumArchitectTest.certifiedPlan(1)).count + 4, "\(what): \(log.count) plans")
            #expect(log.first?.kind == .rejection, "\(what)")
            #expect(log.last?.kind == .outcome && log.last?.haptic == .success, "\(what): the run wins")
            logs.append(log)

            // A memory warning and a tier change reset nothing of the feedback, the lights or the sound.
            presenter.setSound(on: true)
            let lights: MyceliumArchitectLights = presenter.lights
            let feedback: [Plan] = presenter.feedbackLog
            let recipe: AmbientLoopRecipe = presenter.sound.recipe
            presenter.shedCaches()
            #expect(presenter.scene.liveObjectCount == 0, "\(what): the memory warning released the GPU objects")
            session.qualityPin = (entry.tier + 1) % MyceliumArchitectExperienceCore.qualityTiers
            #expect(presenter.lights == lights, "\(what): the eased levels stay")
            #expect(presenter.feedbackLog == feedback, "\(what): the feedback log stays")
            #expect(presenter.sound.recipe == recipe, "\(what): the sound's recipe stays")
            #expect(presenter.sound.wanted && presenter.mirror.soundOn, "\(what): the sound choice stays")
            try MyceliumArchitectTest.draw(session)
            #expect(presenter.feedbackLog == feedback, "\(what): a frame after the change routes nothing")
            #expect(presenter.lights.reducedFlash == lights.reducedFlash)
            presenter.setSound(on: false)
        }
        try #require(logs.count == cases.count)
        for index in 1..<logs.count {
            #expect(logs[index] == logs[0], "case \(index) gives the same feedback log as level-0")
        }
    }
}

private extension String {
    /// The string with its first character upper-cased (as the summary capitalises its sentences).
    var capitalizedForTest: String { prefix(1).uppercased() + dropFirst() }
}
#endif
