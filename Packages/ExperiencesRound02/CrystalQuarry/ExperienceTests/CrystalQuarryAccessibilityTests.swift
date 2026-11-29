// CrystalQuarryAccessibilityTests — feature 536 (R02-G24-06) T-R02G2406-005 (agent D) (FR-R02G2406-001 … 009;
// SC-R02G2406-001 … 005; clarifications Q1–Q5). On the simulator, through the one app's session host, ported from
// Erosion Painter's feature-526 tests. Recorded feedback: the presenter's route is an `ExperienceFeedback` with a
// `RecordingHapticSink`, a `RecordingAnnouncementSink`, a clock moved by hand (1 s before every action, beyond the
// haptic planner's 0.05 s and the announcement planner's 0.5 s) and VoiceOver reported running; the presenter's
// `feedbackClock` reads the same clock, so `CrystalQuarryFeedbackPlan.speaks(_:at:lastOutcomeAt:)` decides on it. The
// presenter's own `feedbackLog` (`CrystalQuarryFeedbackEntry`) holds every routed plan. Every expected entry is built
// from `CrystalQuarryFeedbackPlan` (`after(old:new:)`, `refused(code:)`, `refusalText(code:)`, `summaryText(core:
// cursor:)`, `planeValue(_:)`) on the cores captured before and after each step; the tests describe the current core
// after every action, so the presenter's latest core is the current one, and describing it again routes nothing.
// Labels and values: SwiftUI's accessibility tree is not inspectable from a unit test, so the panel's source is read
// (`#filePath`): every control's modifier run up to its identifier carries a label and a value; the cursor's column and
// row and the selected plane are adjustable; Sound is a Button reading "on" or "off"; the summary element reads the
// mirror's summary; no segmented picker. Level 1 (seed 0) is won with the accessibility operations alone, following its
// certified plan (the adjustable plane steps `plane.select [i ± 1]`, the adjustable column and row steer the cursor,
// then Split, Lift or Unlift on the cursor cell, then Commit): selections and cursor moves route nothing, every split
// or lift routes `after(old:new:)` and the commit the win outcome with a success haptic and 3 stars. A scripted
// sequence (refusals of every reachable kind, a failed commit, a refusal after it, undo, a redo restoring the failure,
// undo, the next certified split or lift, its take-back, undo and redo) records exactly the plans; every refusal reads
// the plan's sentence with an error haptic and the panel shows exactly that sentence. An outcome is held for
// `outcomeHold` (0.5 s): a refusal 0.2 s after a win is logged and felt but not spoken. Frames: with Reduce Motion,
// Reduce Flashing or both, `u_motion` is 0 and the lift shows at once after a commit, so two stills of one planning
// state and two of the won state at different frame times are byte-identical. Sound: the state table (wanted × on
// screen × active) over a `CrystalQuarrySound` with recording loops and voices; the presenter's sound is off by
// default and, off, makes no player and plays no audition; on, on screen and active, a cursor move and a plane
// selection each play the cursor cell's `CrystalQuarryAudition` once. Tiers: the same scripted session at level-0,
// level-1, level-2 and in the fallback gives equal feedback logs and ambient recipes, and a memory warning or a tier
// change resets no eased level, feedback log or sound state. Explicit timestamps, synthetic data, explicit types,
// plain loops, no sleep (except the bounded hint poll of the teaching helpers, unused here), no wall-clock assertion.
// Feature 537 (R02-G24-07) T-R02G2407-006: the control list gains Replay, Step, Stop replay and the replay position
// (identifiers `replay`, `replay-step`, `replay-stop`, `replay-position`); the Sound button's source now saves the
// choice (`saveSound(on: !mirror.soundOn)`, sending `settings.sound`) and the mirror's choice is the state's
// `soundOn`, applied at the first core taken in; `setSound(on:)`, which these tests drive, stays the presenter's
// presentation-only path.
#if os(iOS)
import CoreGraphics
@testable import CrystalQuarryCore
@testable import CrystalQuarryExperience
import Foundation
import Testing
import VisualCoreAudioDSP
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreSimulation
import VisualCoreUI

/// A clock the accessibility tests move by hand.
@MainActor
final class CrystalQuarryA11yClock {
    /// The current time in seconds.
    var now: Double = 100

    /// Moves the clock forward by `seconds`.
    func advance(_ seconds: Double = 1) { now += seconds }
}

/// A loop player that records what it was asked; `play()` fails when `succeeds` is false.
@MainActor
final class CrystalQuarryA11yLoop: CrystalQuarryLoopPlaying {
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
final class CrystalQuarryA11yVoice: CrystalQuarryAuditionPlaying {
    /// Every audition played, oldest first.
    private(set) var played: [CrystalQuarryAudition] = []
    /// How many times `stop()` was called.
    private(set) var stops: Int = 0

    /// A silent recording voice.
    init() {}

    /// Records `audition`; true when it has partials.
    @discardableResult
    func play(_ audition: CrystalQuarryAudition) -> Bool {
        played.append(audition)
        return !audition.partials.isEmpty
    }

    /// Records a stop.
    func stop() { stops += 1 }
}

/// Makes fake loops and voices and keeps them.
@MainActor
final class CrystalQuarryA11yFactory {
    /// Whether the loops made from now on succeed in `play()`.
    var succeeds: Bool = true
    /// Every loop made, oldest first.
    private(set) var made: [CrystalQuarryA11yLoop] = []
    /// The recipe of every loop made, oldest first.
    private(set) var recipes: [AmbientLoopRecipe] = []
    /// Every voice made, oldest first.
    private(set) var voices: [CrystalQuarryA11yVoice] = []

    /// A sound policy starting from `recipe` that makes its players and its voice here.
    func sound(_ recipe: AmbientLoopRecipe) -> CrystalQuarrySound {
        let player: (AmbientLoopRecipe) -> any CrystalQuarryLoopPlaying = { (next: AmbientLoopRecipe) in
            let loop: CrystalQuarryA11yLoop = CrystalQuarryA11yLoop(succeeds: self.succeeds)
            self.made.append(loop)
            self.recipes.append(next)
            return loop
        }
        let voice: () -> any CrystalQuarryAuditionPlaying = {
            let made: CrystalQuarryA11yVoice = CrystalQuarryA11yVoice()
            self.voices.append(made)
            return made
        }
        return CrystalQuarrySound(recipe: recipe, makePlayer: player, makeVoice: voice)
    }
}

/// Helpers of the accessibility tests.
@MainActor
enum CrystalQuarryA11y {
    /// The experience's shell.
    typealias Shell = CrystalQuarryTest.Shell
    /// The feedback plan.
    typealias Plan = CrystalQuarryFeedbackPlan
    /// A feedback log entry.
    typealias Entry = CrystalQuarryFeedbackEntry
    /// The adapter.
    typealias Core = CrystalQuarryExperienceCore
    /// The presenter.
    typealias Presenter = CrystalQuarryPresenter
    /// The mirror.
    typealias Mirror = CrystalQuarryMirror
    /// A kernel action.
    typealias Action = CrystalQuarryAction

    /// A recording route on a presenter.
    struct Recorder {
        /// The haptics played, in order.
        let haptics: RecordingHapticSink
        /// The announcements posted, in order.
        let announcements: RecordingAnnouncementSink
        /// The clock of the route and of the presenter's feedback clock.
        let clock: CrystalQuarryA11yClock
        /// The route itself (for `flush()`).
        let route: ExperienceFeedback
    }

    /// The still width of the frame tests (aspect 1.5).
    nonisolated static let stillWidth: Int = 96
    /// The still height of the frame tests.
    nonisolated static let stillHeight: Int = 64
    /// The impossible day of the refusal script (2027 is not a leap year).
    nonisolated static let impossibleDate: [Double] = [2027, 2, 29]

    /// The panel's controls by identifier name: each needs a label and a value (clarification Q2).
    nonisolated static let controlNames: [String] = [
        "sound", "summary", "column-minus", "column-plus", "row-minus", "row-plus", "column", "row", "cell",
        "plane-minus", "plane-plus", "rotate", "plane", "split", "unsplit", "lift", "unlift", "commit", "undo",
        "redo", "next-level", "inspect-none", "reset-view", "hint", "dismiss-tutorial", "campaign", "daily",
        "practice", "level-minus", "level-plus", "play-level", "level-picked", "replay", "replay-step", "replay-stop",
        "replay-position",
    ]
    /// The adjustable elements (increment and decrement) and the mirror value each reads.
    nonisolated static let adjustables: [(name: String, value: String)] = [
        ("column", "mirror.columnValue"), ("row", "mirror.rowValue"), ("plane", "mirror.planeValue"),
    ]

    /// The refusal codes of clarification Q1 with their sentences.
    nonisolated static let refusalSentences: [(code: String, text: String)] = [
        ("r02-g24.stage", "The level is over: undo a failed commit or go to the next level."),
        ("r02-g24.budget", "No actions are left: take back a split or a lift, or commit."),
        ("r02-g24.stale", "The play changed before the action arrived."),
        ("r02-g24.level", "The next level could not be made."),
        ("r02-g24.generation", "The next level could not be made."),
        ("r02-g24.locked", "That level is not open yet, or there is no next open level."),
        ("r02-g24.date", "That date cannot be used."),
        ("r02-g24.not-whole", "The values must be whole numbers."),
        ("r02-g24.plane", "This level has no plane of that number."),
        ("r02-g24.malformed", "That action is not available now."),
        ("action.out-of-range", "That action is not available now."),
    ]

    /// Opens level `number` (seed `number − 1`) at a 360 × 240-point view (one frame drawn, `setUp` issued and drawn)
    /// and describes the result so the presenter holds the latest core.
    static func open(_ session: ExperienceSession, number: Int = 1, setUp: [Action] = [],
                     reduceMotion: Bool = false, reduceFlashing: Bool = false,
                     configure: ((Presenter) -> Void)? = nil) async throws -> Shell {
        let shell: Shell = try await CrystalQuarryTest.open(session, seed: UInt64(number - 1), setUp: setUp,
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
        let clock: CrystalQuarryA11yClock = CrystalQuarryA11yClock()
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

    /// The current core of `shell`.
    static func core(_ shell: Shell) throws -> Core {
        try CrystalQuarryTest.core(shell)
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

    /// Whether `action` is a plane selection or rotation (planned silently, clarification Q1 open choice 1).
    nonisolated static func isSilent(_ action: Action) -> Bool {
        switch action {
        case .select, .rotate: return true
        default: return false
        }
    }

    /// The cell an action acts on, or nil.
    nonisolated static func cell(of action: Action) -> CrystalQuarryCell? {
        switch action {
        case let .split(cell), let .lift(cell), let .unlift(cell): return cell
        default: return nil
        }
    }

    // MARK: The panel's operations

    /// Steers the cursor to `cell` with the adjustable column and row only (one step each); returns the steps made.
    @discardableResult
    static func steerCursor(_ presenter: Presenter, to cell: CrystalQuarryCell) -> Int {
        var steps: Int = 0
        let mirror: Mirror = presenter.mirror
        for _ in 0..<32 {
            if mirror.cursorColumn == cell.column { break }
            presenter.moveCursor(columns: mirror.cursorColumn < cell.column ? 1 : -1, rows: 0)
            steps += 1
        }
        for _ in 0..<32 {
            if mirror.cursorRow == cell.row { break }
            presenter.moveCursor(columns: 0, rows: mirror.cursorRow < cell.row ? 1 : -1)
            steps += 1
        }
        return steps
    }

    /// Steers the selected plane to `plane` with the adjustable plane element only (`plane.select [i ± 1]`), each
    /// step silent: accepted, nothing routed, no haptic, no announcement, the plane's value in the plan's words.
    static func steerPlane(_ shell: Shell, _ recorder: Recorder, to plane: CrystalQuarryPlane,
                           sourceLocation: SourceLocation = #_sourceLocation) throws {
        let presenter: Presenter = shell.presenter
        let mirror: Mirror = presenter.mirror
        let planes: [CrystalQuarryPlane] = try core(shell).play.level.planes
        let target: Int = try #require(planes.firstIndex(of: plane), sourceLocation: sourceLocation)
        for _ in 0..<planes.count {
            if mirror.planeIndex == target { break }
            let next: Int = mirror.plane(moved: mirror.planeIndex < target ? 1 : -1)
            try silent(shell, recorder, "plane.select", [Double(next)], sourceLocation: sourceLocation)
        }
        #expect(mirror.planeIndex == target, "the adjustable plane reaches \(plane.words)",
                sourceLocation: sourceLocation)
    }

    // MARK: Sending

    /// Sends the accepted `control` through the presenter one clock second later and expects nothing routed: no log
    /// entry, haptic or announcement; the plan of the change is ``CrystalQuarryFeedbackPlan/none``; the plane's value
    /// and the summary follow the new core.
    static func silent(_ shell: Shell, _ recorder: Recorder, _ control: String, _ values: [Double],
                       sourceLocation: SourceLocation = #_sourceLocation) throws {
        let presenter: Presenter = shell.presenter
        let old: Core = try core(shell)
        let logBefore: Int = presenter.feedbackLog.count
        let hapticsBefore: Int = recorder.haptics.played.count
        let spokenBefore: Int = recorder.announcements.announced.count
        recorder.clock.advance()
        let result: ActionResult = presenter.send(control, values, port: shell.port)
        #expect(result == .accepted, "\(control) \(values): \(result.code)", sourceLocation: sourceLocation)
        let new: Core = try core(shell)
        _ = presenter.describe(new)
        #expect(Plan.after(old: old, new: new) == Plan.none, "\(control) plans nothing", sourceLocation: sourceLocation)
        #expect(presenter.feedbackLog.count == logBefore, "\(control) routes nothing", sourceLocation: sourceLocation)
        #expect(recorder.haptics.played.count == hapticsBefore, "\(control) is not felt",
                sourceLocation: sourceLocation)
        #expect(recorder.announcements.announced.count == spokenBefore, "\(control) is not spoken",
                sourceLocation: sourceLocation)
        #expect(presenter.mirror.planeLabel == Plan.planeValue(new.play), sourceLocation: sourceLocation)
        #expect(presenter.mirror.summary == Plan.summaryText(core: new, cursor: presenter.mirror.cursor),
                sourceLocation: sourceLocation)
    }

    /// Sends the accepted `control` through the presenter one clock second later, describes the new core and expects
    /// exactly one routed entry equal to `after(old:new:)`, posted to the sinks; describing again routes nothing; the
    /// panel's message is cleared and the summary follows. Returns the plan.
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
        #expect(presenter.mirror.summary == Plan.summaryText(core: new, cursor: presenter.mirror.cursor),
                sourceLocation: sourceLocation)
        return plan
    }

    /// Sends the refused `control` through the presenter one clock second later; expects a refusal, an unchanged
    /// digest, the refusal plan routed (kind `rejection`, haptic `error`), exactly its sentence in the panel and the
    /// bare code in `refusalLog`. Returns the plan and the bare code.
    @discardableResult
    static func refused(_ shell: Shell, _ recorder: Recorder, _ control: String, _ values: [Double],
                        sourceLocation: SourceLocation = #_sourceLocation) throws -> (plan: Plan, code: String) {
        let presenter: Presenter = shell.presenter
        let digest: String = try CrystalQuarryTest.digest(shell)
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
        #expect(presenter.feedbackLog.last == Entry(plan), sourceLocation: sourceLocation)
        #expect(presenter.mirror.message == plan.text, "the panel shows exactly the plan's sentence",
                sourceLocation: sourceLocation)
        let bare: String = Mirror.bareCode(result.code)
        #expect(presenter.refusalLog.last?.code == bare, sourceLocation: sourceLocation)
        #expect(recorder.haptics.played.count == playedBefore + 1, sourceLocation: sourceLocation)
        #expect(recorder.haptics.played.last == .error, "a refusal plays an error haptic",
                sourceLocation: sourceLocation)
        #expect(recorder.announcements.announced.last == plan.text, sourceLocation: sourceLocation)
        #expect(try CrystalQuarryTest.digest(shell) == digest, "a refusal changes nothing",
                sourceLocation: sourceLocation)
        let count: Int = presenter.feedbackLog.count
        try describe(shell)
        #expect(presenter.feedbackLog.count == count, "describing after a refusal routes nothing",
                sourceLocation: sourceLocation)
        return (plan, bare)
    }

    /// The control and values the accessibility operations send for the certified `action` once the cursor stands on
    /// its cell (Split, Lift or Unlift on the cursor cell, Unsplit, Commit).
    static func operation(_ mirror: Mirror, _ action: Action) -> (control: String, values: [Double]) {
        let cell: [Double] = [Double(mirror.cursorColumn), Double(mirror.cursorRow)]
        switch action {
        case .split: return ("cell.split", cell)
        case .lift: return ("cell.lift", cell)
        case .unlift: return ("cell.unlift", cell)
        case .unsplit: return ("plan.unsplit", [])
        case .commit: return ("quarry.commit", [])
        case .rotate: return ("plane.rotate", [])
        case .select: return ("plane.select", [])
        }
    }

    /// Plays the certified `action` with the accessibility operations alone: a selection by the adjustable plane, a
    /// rotation by Rotate (both silent), any other after steering the cursor by the adjustable column and row (which
    /// routes nothing); returns the routed plan, or nil for a silent action.
    @discardableResult
    static func play(_ shell: Shell, _ recorder: Recorder, _ action: Action,
                     sourceLocation: SourceLocation = #_sourceLocation) throws -> Plan? {
        let presenter: Presenter = shell.presenter
        switch action {
        case let .select(plane):
            try steerPlane(shell, recorder, to: plane, sourceLocation: sourceLocation)
            return nil
        case .rotate:
            try silent(shell, recorder, "plane.rotate", [], sourceLocation: sourceLocation)
            return nil
        default:
            break
        }
        if let cell = cell(of: action) {
            let logBefore: Int = presenter.feedbackLog.count
            steerCursor(presenter, to: cell)
            #expect(presenter.mirror.cursor == cell, "the cursor reaches \(cell.words)", sourceLocation: sourceLocation)
            #expect(presenter.feedbackLog.count == logBefore, "cursor moves route nothing",
                    sourceLocation: sourceLocation)
        }
        let entry: (control: String, values: [Double]) = operation(presenter.mirror, action)
        return try accepted(shell, recorder, entry.control, entry.values, sourceLocation: sourceLocation)
    }

    /// The scripted session of the tier test, through the presenter with a frame drawn and the core described after
    /// each step: a refused undo, the certified plan of level 1, undo, redo and the commit.
    static func scriptedSession(_ session: ExperienceSession, _ shell: Shell) throws {
        let presenter: Presenter = shell.presenter
        let level: CrystalQuarryLevel = try core(shell).play.level
        var sends: [(control: String, values: [Double])] = [("play.undo", [])]
        for action in try CrystalQuarryTest.certifiedPlan(1) {
            sends.append(CrystalQuarryTest.control(action, level: level))
        }
        sends.append(("play.undo", []))
        sends.append(("play.redo", []))
        sends.append(("quarry.commit", []))
        for send in sends {
            _ = presenter.send(send.control, send.values, port: shell.port)
            try CrystalQuarryTest.draw(session)
            try describe(shell)
        }
    }

    // MARK: The panel's source

    /// The panel's source text (`Experience/CrystalQuarryControls.swift`, beside this test's folder).
    static func panelSource() throws -> String {
        let tests: URL = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        let file: URL = tests.deletingLastPathComponent().appendingPathComponent("Experience")
            .appendingPathComponent("CrystalQuarryControls.swift")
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

/// The accessibility, comfort, sound and tier tests of Crystal Quarry's presenter, scene and panel.
@MainActor
@Suite(.serialized) struct CrystalQuarryAccessibilityTests {
    /// The helpers.
    typealias Access = CrystalQuarryA11y
    /// The feedback plan.
    typealias Plan = CrystalQuarryFeedbackPlan
    /// A feedback log entry.
    typealias Entry = CrystalQuarryFeedbackEntry
    /// The presenter.
    typealias Presenter = CrystalQuarryPresenter
    /// The adapter.
    typealias Core = CrystalQuarryExperienceCore
    /// The mirror.
    typealias Mirror = CrystalQuarryMirror
    /// A kernel action.
    typealias Action = CrystalQuarryAction

    // MARK: Labels, values and the summary element (FR-R02G2406-001; SC-R02G2406-001; clarification Q2)

    /// The panel's source gives every control a label and a value before its identifier; the column, row and plane
    /// are adjustable and read the mirror's words; Sound is a Button reading "on" or "off"; the summary element reads
    /// the mirror's summary; the panel keeps a 520-point readable width and has no segmented picker or toggle.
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
        #expect(!source.contains("Toggle("), "the Sound toggle is a Button")
        let sound: Substring? = Access.modifierRun("sound", in: source)
        #expect(sound?.contains("mirror.soundOn ? \"on\" : \"off\"") == true, "Sound reads on or off")
        // Since feature 537 (R02-G24-07) T-R02G2407-006 the button saves the choice through `settings.sound`.
        #expect(sound?.contains("saveSound(on: !mirror.soundOn)") == true, "the button saves the sound choice")
        let summary: Substring? = Access.modifierRun("summary", in: source)
        #expect(summary?.contains(".accessibilityValue(mirror.summary)") == true, "the summary reads the plan's words")
        #expect(CrystalQuarryControls.readableWidth == 520)
        let names: [String] = CrystalQuarryControls.identifierNames
        #expect(Set(names).count == names.count, "every identifier name is listed once")
        for name in ["column", "row", "plane", "summary", "sound", "replay", "replay-step", "replay-stop",
                     "replay-position"] {
            #expect(names.contains(name), "\(name) is listed")
        }
    }

    /// After level 1 is described the column, row and plane values and the summary read the words of clarification
    /// Q2; describing the opening routes nothing; the sound is off; every refusal code reads the plan's sentence, with
    /// or without the engine's prefix, and the mirror's refusal text forwards to it.
    @Test func valuesAndRefusalSentencesAreInWords() throws {
        let presenter: Presenter = Presenter(reduceMotion: false, reduceFlashing: false)
        Access.quiet(presenter)
        let core: Core = try Core.opening(number: 1)
        _ = presenter.describe(core)
        let mirror: Mirror = presenter.mirror
        let level: CrystalQuarryLevel = core.play.level
        let cell: CrystalQuarryCell = mirror.cursor
        let words: String = level.cellDescription(cell, plan: core.play.plan, report: core.play.report)
        #expect(mirror.columnValue == "column \(cell.column + 1) of \(level.width), " + words, "\(mirror.columnValue)")
        #expect(mirror.rowValue == "row \(cell.row + 1) of \(level.height), " + words, "\(mirror.rowValue)")
        #expect(mirror.planeLabel == Plan.planeValue(core.play), "\(mirror.planeLabel)")
        let summary: String = Plan.summaryText(core: core, cursor: cell)
        #expect(mirror.summary == summary, "\(mirror.summary)")
        #expect(presenter.summaryText == summary)
        #expect(mirror.summary.hasSuffix(". Level 1, band 1."), "\(mirror.summary)")
        #expect(presenter.feedbackLog.isEmpty, "describing the opening plans nothing")
        #expect(!core.soundOn, "the saved sound choice is off by default (feature 537)")
        #expect(!mirror.soundOn, "the Sound toggle reads the state's choice: off by default")
        for entry in Access.refusalSentences {
            let plan: Plan = Plan.refused(code: entry.code)
            #expect(plan.text == entry.text, "\(entry.code): \(plan.text ?? "nil")")
            #expect(plan.kind == .rejection)
            #expect(plan.haptic == .error)
            #expect(Plan.refusalText(code: Plan.rulePrefix + entry.code) == entry.text, "\(entry.code) prefixed")
            #expect(Mirror.refusalText(code: entry.code) == entry.text, "the mirror forwards \(entry.code)")
        }
    }

    // MARK: The accessibility operations alone (SC-R02G2406-001; clarifications Q1, Q2)

    /// Level 1 (seed 0) is won with the accessibility operations alone, following its certified plan: selections by
    /// the adjustable plane and cursor moves route nothing; every split or lift routes exactly `after(old:new:)` as a
    /// `state` with a `selection` haptic and the progress tail; the commit routes the win outcome with a `success`
    /// haptic and 3 stars; the sinks hold the plans' words and haptics in order.
    @Test func levelOneWonWithTheAccessibilityOperations() async throws {
        let session: ExperienceSession = ExperienceSession()
        defer { session.close() }
        let shell: Access.Shell = try await Access.open(session, number: 1)
        let presenter: Presenter = shell.presenter
        let recorder: Access.Recorder = Access.record(presenter)
        let logBase: Int = presenter.feedbackLog.count
        let plan: [Action] = try CrystalQuarryTest.certifiedPlan(1)
        try #require(!plan.isEmpty, "level 1 has a certified plan")
        var expected: [Plan] = []
        for action in plan {
            guard let step = try Access.play(shell, recorder, action) else {
                #expect(Access.isSilent(action), "\(action) is silent")
                continue
            }
            #expect(step.kind == .state, "\(action)")
            #expect(step.haptic == .selection, "\(action)")
            #expect(step.text?.hasSuffix(" left.") == true, "\(step.text ?? "nil")")
            #expect(step.text?.contains(" target gems exposed, energy ") == true, "\(step.text ?? "nil")")
            expected.append(step)
        }
        let before: Core = try Access.core(shell)
        try #require(before.play.stage == .playing, "\(before.play.stage)")
        #expect(before.play.report.wins, "committing now would win")
        let commit: Plan = try Access.accepted(shell, recorder, "quarry.commit", [])
        expected.append(commit)
        let won: Core = try Access.core(shell)
        #expect(won.play.stage == .won, "\(won.play.stage)")
        let log: [Entry] = Array(presenter.feedbackLog.dropFirst(logBase))
        #expect(log == Access.entries(expected))
        #expect(commit.kind == .outcome)
        #expect(commit.haptic == .success)
        #expect(commit.trigger == "quarry.commit")
        let winText: String = commit.text ?? ""
        #expect(winText.hasPrefix(Plan.wonText + " Level won spending "), "\(winText)")
        #expect(winText.hasSuffix(", 3 of 3 stars."), "the certified plan earns 3 stars: \(winText)")
        #expect(recorder.announcements.announced == Access.texts(expected), "\(recorder.announcements.announced)")
        #expect(recorder.haptics.played == Access.haptics(expected), "\(recorder.haptics.played)")
        #expect(presenter.mirror.message == nil)
        #expect(presenter.sound.auditionsPlayed == 0, "the sound off plays no audition")
    }

    /// The adjustable column and row clamp to the lattice and the adjustable plane and Rotate select planes, all
    /// silent: no plan, haptic or announcement; the column, row and plane values and the summary follow; the column
    /// and row never change the digest.
    @Test func adjustablesAndPlaneSelectionAreSilent() async throws {
        let session: ExperienceSession = ExperienceSession()
        defer { session.close() }
        let shell: Access.Shell = try await Access.open(session, number: 1)
        let presenter: Presenter = shell.presenter
        let recorder: Access.Recorder = Access.record(presenter)
        let mirror: Mirror = presenter.mirror
        let opening: Core = try Access.core(shell)
        let digest: String = try CrystalQuarryTest.digest(shell)
        let width: Int = opening.play.level.width
        let height: Int = opening.play.level.height
        for _ in 0..<(width + 2) { presenter.moveCursor(columns: 1, rows: 0) }
        #expect(mirror.cursorColumn == width - 1, "the column clamps at the right edge")
        #expect(mirror.columnValue.hasPrefix("column \(width) of \(width), "), "\(mirror.columnValue)")
        for _ in 0..<(height + 2) { presenter.moveCursor(columns: 0, rows: 1) }
        #expect(mirror.cursorRow == height - 1, "the row clamps at the far edge")
        #expect(mirror.rowValue.hasPrefix("row \(height) of \(height), "), "\(mirror.rowValue)")
        #expect(mirror.summary == Plan.summaryText(core: opening, cursor: mirror.cursor))
        for _ in 0..<(width + 2) { presenter.moveCursor(columns: -1, rows: 0) }
        for _ in 0..<(height + 2) { presenter.moveCursor(columns: 0, rows: -1) }
        #expect(mirror.cursor == CrystalQuarryCell(column: 0, row: 0), "the cursor clamps at the near corner")
        #expect(try CrystalQuarryTest.digest(shell) == digest, "the cursor never changes the digest")
        #expect(presenter.feedbackLog.isEmpty, "cursor moves plan nothing")

        let planes: Int = opening.play.level.planes.count
        if planes > 1 {
            let up: Int = mirror.plane(moved: 1) != mirror.planeIndex ? 1 : -1
            try Access.silent(shell, recorder, "plane.select", [Double(mirror.plane(moved: up))])
            try Access.silent(shell, recorder, "plane.select", [Double(mirror.plane(moved: -up))])
        }
        #expect(mirror.plane(moved: planes + 4) == planes - 1, "the plane clamps at the last")
        #expect(mirror.plane(moved: -(planes + 4)) == 0, "the plane clamps at the first")
        try Access.silent(shell, recorder, "plane.rotate", [])
        #expect(presenter.feedbackLog.isEmpty, "selections and rotations plan nothing")
        #expect(recorder.announcements.announced.isEmpty)
        #expect(recorder.haptics.played.isEmpty)
    }

    // MARK: A scripted sequence (SC-R02G2406-002; clarifications Q1)

    /// On level 1: refusals — undo with nothing to undo, a plane number past the level's, a value that is not whole,
    /// a level not open yet and an impossible date — each read in the plan's sentence with an error haptic; the
    /// failing commit (outcome, warning); a commit after it ("The level is over: …"); undo (state); a redo restoring
    /// the failure (outcome); undo; the next certified split or lift (state), its take-back, undo and redo: the log,
    /// the announcements and the haptics equal the plans exactly.
    @Test func scriptedSequenceAnnouncesExactlyThePlans() async throws {
        let setUp: [Action] = try #require(try CrystalQuarryTeaching.failingSetUp(), "level 1 has a failing commit")
        let certified: [Action] = try CrystalQuarryTest.certifiedPlan(1)
        let session: ExperienceSession = ExperienceSession()
        defer { session.close() }
        let shell: Access.Shell = try await Access.open(session, number: 1)
        let presenter: Presenter = shell.presenter
        let recorder: Access.Recorder = Access.record(presenter)
        let opening: Core = try Access.core(shell)
        let logBase: Int = presenter.feedbackLog.count
        var expected: [Plan] = []

        // Refusals, each in the plan's sentence.
        let undo: (plan: Plan, code: String) = try Access.refused(shell, recorder, "play.undo", [])
        #expect(undo.code == "r02-g24.action", "\(undo.code)")
        expected.append(undo.plan)
        let planes: Int = opening.play.level.planes.count
        if planes <= Core.planeRange.upperBound {
            let past: (plan: Plan, code: String) = try Access.refused(shell, recorder, "plane.select",
                                                                      [Double(planes)])
            #expect(past.code == "r02-g24.plane", "\(past.code)")
            #expect(past.plan.text == "This level has no plane of that number.")
            expected.append(past.plan)
        }
        let whole: (plan: Plan, code: String) = try Access.refused(shell, recorder, "plane.select", [0.5])
        #expect(whole.code == "r02-g24.not-whole", "\(whole.code)")
        #expect(whole.plan.text == "The values must be whole numbers.")
        expected.append(whole.plan)
        if opening.progress.frontier == 1 {
            let locked: (plan: Plan, code: String) = try Access.refused(shell, recorder, "level.select", [2])
            #expect(locked.code == "r02-g24.locked", "\(locked.code)")
            expected.append(locked.plan)
        }
        let date: (plan: Plan, code: String) = try Access.refused(shell, recorder, "mode.daily", Access.impossibleDate)
        #expect(date.code == "r02-g24.date", "\(date.code)")
        #expect(date.plan.text == "That date cannot be used.")
        expected.append(date.plan)

        // The failing set-up, then the commit.
        for action in setUp {
            if let step = try Access.play(shell, recorder, action) { expected.append(step) }
        }
        let failed: Plan = try Access.accepted(shell, recorder, "quarry.commit", [])
        try #require(try Access.core(shell).play.stage == .failed, "the commit fails")
        #expect(failed.kind == .outcome)
        #expect(failed.haptic == .warning)
        expected.append(failed)
        let ended: (plan: Plan, code: String) = try Access.refused(shell, recorder, "quarry.commit", [])
        #expect(ended.code == "r02-g24.stage", "\(ended.code)")
        #expect(ended.plan.text == "The level is over: undo a failed commit or go to the next level.")
        expected.append(ended.plan)
        let undone: Plan = try Access.accepted(shell, recorder, "play.undo", [])
        #expect(undone.kind == .state, "an undo out of a failed play is a state")
        #expect(undone.haptic == .selection)
        #expect(undone.text?.hasPrefix("Undone. ") == true, "\(undone.text ?? "nil")")
        expected.append(undone)
        let restored: Plan = try Access.accepted(shell, recorder, "play.redo", [])
        #expect(try Access.core(shell).play.stage == .failed, "the redo restores the failed commit")
        #expect(restored.kind == .outcome, "a redo that commits again plans only the outcome")
        #expect(restored.haptic == .warning)
        expected.append(restored)
        expected.append(try Access.accepted(shell, recorder, "play.undo", []))

        // The next certified split or lift, its take-back, undo and redo.
        var next: Action?
        var index: Int = setUp.count
        while index < certified.count && next == nil {
            let action: Action = certified[index]
            if Access.isSilent(action) {
                try Access.play(shell, recorder, action)
            } else {
                next = action
            }
            index += 1
        }
        let change: Action = try #require(next, "a certified split or lift follows the failing set-up")
        let made: Plan = try #require(try Access.play(shell, recorder, change))
        #expect(made.kind == .state)
        #expect(made.haptic == .selection)
        let madeWords: String
        switch change {
        case .split: madeWords = "Split "
        default: madeWords = "Lifted piece "
        }
        #expect(made.text?.hasPrefix(madeWords) == true, "\(made.text ?? "nil")")
        expected.append(made)
        let takeBack: (control: String, values: [Double])
        switch change {
        case .split: takeBack = ("plan.unsplit", [])
        default: takeBack = Access.operation(presenter.mirror, .unlift(presenter.mirror.cursor))
        }
        let back: Plan = try Access.accepted(shell, recorder, takeBack.control, takeBack.values)
        let backWords: String
        switch change {
        case .split: backWords = " taken back. "
        default: backWords = "Put back piece "
        }
        #expect(back.text?.contains(backWords) == true, "\(back.text ?? "nil")")
        expected.append(back)
        let undoBack: Plan = try Access.accepted(shell, recorder, "play.undo", [])
        #expect(undoBack.text?.hasPrefix("Undone. ") == true, "\(undoBack.text ?? "nil")")
        expected.append(undoBack)
        let redo: Plan = try Access.accepted(shell, recorder, "play.redo", [])
        #expect(redo.text?.hasPrefix("Redone. ") == true, "\(redo.text ?? "nil")")
        #expect(redo.haptic == .selection)
        expected.append(redo)

        let log: [Entry] = Array(presenter.feedbackLog.dropFirst(logBase))
        #expect(log == Access.entries(expected))
        #expect(recorder.announcements.announced == Access.texts(expected), "\(recorder.announcements.announced)")
        #expect(recorder.haptics.played == Access.haptics(expected), "\(recorder.haptics.played)")
    }

    /// An outcome is held for `outcomeHold` (research R2): a refusal 0.2 s after the winning commit is logged and felt
    /// (an error haptic) but not spoken, so the win stays the last announcement, also after a flush; a refusal from
    /// 0.5 s after the outcome is spoken again.
    @Test func outcomeIsHeldHalfASecondNotReplaced() async throws {
        let session: ExperienceSession = ExperienceSession()
        defer { session.close() }
        let shell: Access.Shell = try await Access.open(session, number: 1,
                                                        setUp: try CrystalQuarryTest.certifiedPlan(1))
        let presenter: Presenter = shell.presenter
        let recorder: Access.Recorder = Access.record(presenter)
        #expect(Plan.outcomeHold == 0.5)
        let win: Plan = try Access.accepted(shell, recorder, "quarry.commit", [])
        try #require(win.kind == .outcome, "\(win.kind.map { "\($0)" } ?? "nil")")
        let winText: String = try #require(win.text)
        let outcomeAt: Double = recorder.clock.now
        let spoken: Int = recorder.announcements.announced.count
        let felt: Int = recorder.haptics.played.count
        let logged: Int = presenter.feedbackLog.count

        recorder.clock.advance(0.2)
        let result: ActionResult = presenter.send("quarry.commit", [], port: shell.port)
        #expect(!result.isAccepted, "a commit after the win is refused")
        let refusal: Plan = Plan.refused(code: result.code)
        #expect(!Plan.speaks(.rejection, at: recorder.clock.now, lastOutcomeAt: outcomeAt))
        #expect(presenter.feedbackLog.count == logged + 1, "the held refusal is logged")
        #expect(presenter.feedbackLog.last == Entry(refusal))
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
        let again: ActionResult = presenter.send("quarry.commit", [], port: shell.port)
        #expect(!again.isAccepted)
        #expect(recorder.announcements.announced.count == spoken + 1, "from 0.5 s the refusal is spoken")
        #expect(recorder.announcements.announced.last == Plan.refusalText(code: again.code))
    }

    // MARK: Reduce Motion and Reduce Flashing frames (FR-R02G2406-004; SC-R02G2406-003; clarification Q3)

    /// With Reduce Motion, Reduce Flashing or both, `u_motion` is 0: two stills of one planning state are identical;
    /// after the commit the lift shows at once (lift fraction 1 on the first frame), the lights settle at the won
    /// targets (`u_won` = `wonLight(won: true, limit:)`) and two stills of the won state are identical. Without either,
    /// `u_motion` is 1 and the first frame after the commit starts the rise at 0.
    @Test func framesBetweenActionsAreStill() async throws {
        let plan: [Action] = try CrystalQuarryTest.certifiedPlan(1)
        let modes: [(motion: Bool, flashing: Bool)] = [(true, false), (false, true), (true, true)]
        let w: Int = Access.stillWidth
        let h: Int = Access.stillHeight
        for mode in modes {
            let what: String = "Reduce Motion \(mode.motion), Reduce Flashing \(mode.flashing)"
            let session: ExperienceSession = ExperienceSession()
            defer { session.close() }
            let shell: Access.Shell = try await Access.open(session, number: 1, setUp: plan,
                                                            reduceMotion: mode.motion, reduceFlashing: mode.flashing)
            let presenter: Presenter = shell.presenter
            Access.quiet(presenter)
            #expect(presenter.scene.reducedFlash == mode.flashing, "\(what)")
            #expect(presenter.lights.reducedFlash == mode.flashing, "\(what)")
            #expect(presenter.scene.motion == 0, "\(what): the dashes, sparkle and dust stand still")
            let planning: [UInt8] = try CrystalQuarryTest.still(session, width: w, height: h, time: 3)
            let planningLate: [UInt8] = try CrystalQuarryTest.still(session, width: w, height: h, time: 4.3)
            #expect(CrystalQuarryTest.drawnPixels(planning) > 0, "\(what): the still shows the slab")
            #expect(planning == planningLate, "\(what): a planning state is still between actions")

            let commit: ActionResult = shell.handle(control: "quarry.commit", values: [])
            #expect(commit == .accepted, "\(what): \(commit.code)")
            try CrystalQuarryTest.draw(session)
            #expect(presenter.lastSnapshot?.liftFraction == 1, "\(what): the lift shows at once")
            let base: Double = 10
            _ = try CrystalQuarryTest.still(session, width: w, height: h, time: base)
            _ = try CrystalQuarryTest.still(session, width: w, height: h, time: base + 0.5)
            let early: [UInt8] = try CrystalQuarryTest.still(session, width: w, height: h, time: base + 0.75)
            let earlyLights: CrystalQuarryLights = presenter.lights
            let late: [UInt8] = try CrystalQuarryTest.still(session, width: w, height: h, time: base + 1.9)
            #expect(presenter.lights == earlyLights, "\(what): the lights do not move")
            #expect(presenter.lights.isSettled, "\(what): the lights rest")
            #expect(presenter.lights.won == 1, "\(what): the won level rests at 1")
            #expect(presenter.lights.glow == CrystalQuarryLights.glowWon, "\(what): the glow rests once won")
            #expect(presenter.scene.lights == presenter.lights, "\(what): the scene draws the presenter's lights")
            let rest: Double = CrystalQuarryShaders.wonLight(won: true, limit: presenter.scene.glowLimit)
            #expect(presenter.scene.lastWonLight == rest, "\(what): u_won \(presenter.scene.lastWonLight)")
            #expect(early == late, "\(what): stills at 0.75 s and 1.9 s are identical")
        }
        let session: ExperienceSession = ExperienceSession()
        defer { session.close() }
        let plain: Access.Shell = try await Access.open(session, number: 1, setUp: plan + [.commit])
        #expect(plain.presenter.scene.motion == 1, "without either setting the dashes move")
        #expect(plain.presenter.lastSnapshot?.liftFraction == 0, "without either setting the rise starts at 0")
    }

    // MARK: Sound (FR-R02G2406-006; SC-R02G2406-004; clarification Q4)

    /// The loop plays exactly when wanted, on screen and active, over all 8 combinations, and an audition plays only
    /// then; the sound off makes no player and no voice; each input turning off stops the loop; a failed start leaves
    /// the choice on; a new player is made only for a different recipe or the toggle turning on.
    @Test func soundStateTable() throws {
        typealias Recipe = CrystalQuarrySoundRecipe
        let opening: Core = try Core.opening(number: 1)
        let wonCore: Core = try CrystalQuarryTest.coreAfter(1, try CrystalQuarryTest.committedPlan(1))
        try #require(wonCore.play.stage == .won, "\(wonCore.play.stage)")
        let calm: AmbientLoopRecipe = Recipe.recipe(play: opening.play)
        let won: AmbientLoopRecipe = Recipe.recipe(play: wonCore.play)
        try #require(calm != won, "a won play sounds different")
        let sample: CrystalQuarryAudition = CrystalQuarryAudition.of(column: 0, canAct: true)

        for combination in 0..<8 {
            let wanted: Bool = combination & 1 != 0
            let onScreen: Bool = combination & 2 != 0
            let active: Bool = combination & 4 != 0
            let factory: CrystalQuarryA11yFactory = CrystalQuarryA11yFactory()
            let sound: CrystalQuarrySound = factory.sound(calm)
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

        let toggles: CrystalQuarryA11yFactory = CrystalQuarryA11yFactory()
        let live: CrystalQuarrySound = toggles.sound(calm)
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

        let failing: CrystalQuarryA11yFactory = CrystalQuarryA11yFactory()
        failing.succeeds = false
        let silent: CrystalQuarrySound = failing.sound(calm)
        silent.setOnScreen(true)
        silent.setWanted(true)
        #expect(!silent.started, "a failed start leaves the game silent")
        #expect(silent.shouldPlay, "the choice stays on")
    }

    /// The presenter's sound is off by default and, off, makes no player and plays no audition for a cursor move or a
    /// plane selection; on, on screen and active, a cursor move plays the new cursor cell's audition once (a clamped
    /// move none) and a plane selection plays one; the recipe follows the play; turning it off silences it again.
    @Test func presenterSoundOffByDefaultAndToggles() throws {
        let presenter: Presenter = Presenter(reduceMotion: true, reduceFlashing: false)
        Access.quiet(presenter)
        let opening: Core = try Core.opening(number: 1)
        _ = presenter.describe(opening)
        #expect(!opening.soundOn, "the saved choice is off by default (feature 537)")
        #expect(!presenter.mirror.soundOn, "the sound is off by default: the state's choice is applied")
        #expect(!presenter.sound.wanted)
        #expect(presenter.sound.recipe == CrystalQuarrySoundRecipe.recipe(play: opening.play))
        presenter.controlsAppeared()
        presenter.sceneActive(true)
        presenter.moveCursor(columns: 1, rows: 0)
        var selected: Core = opening
        let planes: [CrystalQuarryPlane] = opening.play.level.planes
        if planes.count > 1 {
            let other: Int = presenter.mirror.planeIndex == 0 ? 1 : 0
            let select: ExperienceAction = ExperienceAction(control: "plane.select", values: [Double(other)], step: 0)
            let result: ActionResult = selected.apply(select)
            #expect(result == .accepted, "\(result.code)")
            _ = presenter.describe(selected)
        }
        #expect(presenter.sound.auditionsPlayed == 0, "the sound off plays no audition")
        #expect(presenter.sound.playersMade == 0, "the sound off makes no player")
        #expect(presenter.sound.player == nil)
        #expect(presenter.sound.voice == nil)
        #expect(presenter.feedbackLog.isEmpty, "a cursor move and a selection are not announced")

        presenter.setSound(on: true)
        #expect(presenter.mirror.soundOn)
        #expect(presenter.sound.shouldPlay)
        #expect(presenter.sound.playersMade == 1, "the toggle turning on makes the loop's player")
        presenter.moveCursor(columns: -1, rows: 0)
        presenter.moveCursor(columns: 0, rows: -1)
        let clamped: Int = presenter.sound.auditionsPlayed
        presenter.moveCursor(columns: -1, rows: -1)
        #expect(presenter.sound.auditionsPlayed == clamped, "a move clamped at the corner plays none")
        presenter.moveCursor(columns: 1, rows: 0)
        #expect(presenter.sound.auditionsPlayed == clamped + 1, "a cursor move plays one audition")
        let cell: CrystalQuarryCell = presenter.mirror.cursor
        let expected: CrystalQuarryAudition = CrystalQuarryAudition.of(
            column: cell.column, canAct: CrystalQuarryAudition.canAct(cell, play: selected.play))
        #expect(presenter.sound.lastAudition == expected)
        if planes.count > 1 {
            var back: Core = selected
            let first: Int = planes.firstIndex(of: opening.play.selected) ?? 0
            let select: ExperienceAction = ExperienceAction(control: "plane.select", values: [Double(first)], step: 0)
            let result: ActionResult = back.apply(select)
            #expect(result == .accepted, "\(result.code)")
            let beforeSelect: Int = presenter.sound.auditionsPlayed
            _ = presenter.describe(back)
            #expect(presenter.sound.auditionsPlayed == beforeSelect + 1, "a plane selection plays one audition")
            _ = presenter.describe(back)
            #expect(presenter.sound.auditionsPlayed == beforeSelect + 1, "describing again plays none")
            #expect(presenter.feedbackLog.isEmpty, "a selection is not announced")
        }
        presenter.setSound(on: false)
        #expect(!presenter.mirror.soundOn)
        #expect(!presenter.sound.shouldPlay)
        let silentCount: Int = presenter.sound.auditionsPlayed
        presenter.moveCursor(columns: 1, rows: 0)
        #expect(presenter.sound.auditionsPlayed == silentCount, "no audition once the sound is off")
        presenter.controlsDisappeared()
    }

    // MARK: Tier-safe presentation (FR-R02G2406-007, 008; SC-R02G2406-005)

    /// The same scripted session (a refused undo, level 1's certified plan, undo, redo and the commit, a frame drawn
    /// after each step) at level-0, level-1, level-2 and in the fallback gives equal feedback logs and ambient recipes;
    /// afterwards a memory warning and a tier change reset no eased level, feedback log or sound state.
    @Test func feedbackLogsAreEqualAtEveryTierAndInTheFallback() async throws {
        let certified: [Action] = try CrystalQuarryTest.certifiedPlan(1)
        var audible: Int = 0
        for action in certified where !Access.isSilent(action) { audible += 1 }
        var logs: [[Entry]] = []
        var recipes: [AmbientLoopRecipe] = []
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
            let log: [Entry] = Array(presenter.feedbackLog.dropFirst(logBase))
            #expect(log.count == audible + 4, "\(what): \(log.count) entries")
            #expect(log.first?.kind == .rejection, "\(what)")
            #expect(log.last?.kind == .outcome && log.last?.haptic == .success, "\(what): the commit wins")
            logs.append(log)
            recipes.append(presenter.sound.recipe)

            presenter.setSound(on: true)
            let lights: CrystalQuarryLights = presenter.lights
            let feedback: [Entry] = presenter.feedbackLog
            let recipe: AmbientLoopRecipe = presenter.sound.recipe
            presenter.shedCaches()
            session.qualityPin = (entry.tier + 1) % Core.qualityTiers
            #expect(presenter.lights == lights, "\(what): the eased levels stay")
            #expect(presenter.feedbackLog == feedback, "\(what): the feedback log stays")
            #expect(presenter.sound.recipe == recipe, "\(what): the sound's recipe stays")
            #expect(presenter.sound.wanted && presenter.mirror.soundOn, "\(what): the sound choice stays")
            try CrystalQuarryTest.draw(session)
            #expect(presenter.feedbackLog == feedback, "\(what): a frame after the change routes nothing")
            presenter.setSound(on: false)
        }
        try #require(logs.count == cases.count)
        for index in 1..<logs.count {
            #expect(logs[index] == logs[0], "case \(index) gives the same feedback log as level-0")
            #expect(recipes[index] == recipes[0], "case \(index) holds the same ambient recipe as level-0")
        }
    }
}
#endif
