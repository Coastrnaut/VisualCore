// RippleClockworkSessionTests — feature R03-G02-09 T-R03G0209-017 (agent I) (FR-R03G0209-007, 012; SC-R03G0209-004;
// US3; clarification 3; implement amendment A4; data-model.md §Session transcript). One scripted session on one
// simulator host joins the input view (`RippleClockworkInputView`), the experience core
// (`RippleClockworkExperienceCore`, seed 0, rc-001), the guide panel (`RippleClockworkGuideView`, the status line) and
// the lit drawing (`RippleClockworkLitDrawing` with its ripple sheet, tier 0, scene tick 0, the interaction's camera)
// and runs 12 checkpoints in this order, as Harmonic Helix's session of R03-G01-09:
//   fresh, tutorial-1, stale-tick, touch-turn, voiceover-set, blocked-commit, undo, solving-commit, save, restore,
//   watch-start, watch-end.
// The host plays the presenter's part: every output of the input view is drained in order, its actions are applied
// to the core as `ExperienceAction`s, a refusal of the rules is turned into feedback with
// `RippleClockworkInteraction.rejected(_:action:state:)` (cue, then the announcement when the reason has one), and the
// view is updated with the preview snapshot, the play state and the next tick. The status line shows, by priority,
// the last refusal text, the watching text (`watchText`, "Step p of n") or `ClockFeedback.sentence(for:)` of the play
// status (Core), over the tutorial instruction (`ClockTutorial.instruction`) once the panel has been presented.
// Script notes (A4): the stale tick (lastTick − 1) is refused silently by design (cue `none`, no text, R03-G02-06), so
// the stale-tick checkpoint also opens the locked rc-002, refused `r03-g02.locked` with its text shown and announced.
// The touch turn is the twist of `RippleClockworkInputTests` (6 tangential moves of 0.375 step travels on ring 0); the
// VoiceOver set is one increment and one activation of gear 0's element; the solving commit restarts (⌘R, free) and
// plays rc-001's catalog witness move by move with the keys (select the gear, → or ← per step, Return), then Check.
// At each checkpoint the session records, with the shared `SessionCheckpoint` (VisualCoreTestSupport):
//   - core: the state digest hex (`writeDigest` into a `DigestBuilder` with the engine's domain, the experience id
//     "r03-g02.ripple-clockwork", as `ClockSaveStates.digest` of the Scene tests);
//   - frame: the SHA-256 hex of the RGBA bytes of a 128 × 128 lit frame of what the player sees (the preview settings
//     with the selected gear's ring highlighted at `highlightGain`, or the watched copy while watching);
//   - accessibility: "status: <the status label's spoken text>" and, per gear (dial) element of the input view,
//     " | <label>: <accessibility value>".
// The checkpoints are compared with `Fixtures/session-transcript.json` by `SessionTranscript.differences` (one message
// per difference, naming the checkpoint); with `VC_WRITE_GOLDENS=1` the transcript is written with `encoded()` to the
// source fixture (found through #filePath) and the test then fails on purpose, so a written run is never a pass.
// Refused actions (a stale tick, a locked level, a step past the end of watching) leave the digest unchanged. Every
// host is destroyed with no leaked GPU object and no lit part or sheet left. No clock, no random source, no wall-clock
// assertion. Explicit types, plain loops.
// R03-G03-09 T-R03G0309-007 (agent D): adopts the shared fixture helpers `RegressionFixtures` (VisualCoreTestSupport):
// the write switch, the source path, the bundle lookup and decode of the pinned transcript and its atomic write.
#if os(iOS)
import Foundation
import RippleClockworkCore
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreTestSupport
@testable import RippleClockworkExperience
@testable import RippleClockworkScene

/// The input view, the experience core, the guide panel and the lit drawing of one session (test only). The host
/// does what the presenter will do: drain the view's outputs, apply their actions to the core, report refusals and
/// update the view, the status line and the drawing.
@MainActor final class RippleClockworkSessionHost {
    /// The phone viewport of the input view, points (the viewport of RippleClockworkInputTests).
    static let viewFrame: CGRect = CGRect(x: 0, y: 0, width: 390, height: 844)
    /// The guide panel's frame, points.
    static let guideFrame: CGRect = CGRect(x: 0, y: 0, width: 390, height: 240)
    /// The frame edge in pixels (clarification 3).
    static let frameSize: Int = 128
    /// The scene tick of every drawn frame (the particle at tick 0, as the golden set).
    static let sceneTick: Int = 0
    /// The quality tier of every drawn frame (the richest look).
    static let tier: Int = 0

    private(set) var core: RippleClockworkExperienceCore
    let view: RippleClockworkInputView
    let guide: RippleClockworkGuideView
    let outputs: ClockOutputLog
    let guideLog: ClockGuideLog
    let drawing: RippleClockworkLitDrawing
    let renderHost: RenderHost
    let look: ClockLook
    /// The tick of the next play action (the play's last tick + 1).
    private(set) var tick: Int
    /// The tutorial step shown (0 turn, 1 check, 2 order, 3 free), from the core's progress and the accepted events.
    private(set) var tutorialStep: Int
    /// Whether the tutorial and status panel has been presented.
    var guideStarted: Bool
    /// The text of the last refusal, shown until the next accepted action.
    private(set) var refusalText: String?
    /// The cues of every refusal, "<cue>@<gear or -1>", in order.
    private(set) var cues: [String] = []
    /// The result code of the last action applied.
    private(set) var lastCode: String = "accepted"
    /// The outputs of `outputs` already drained.
    private var drained: Int = 0

    /// A host over `core` at its play: the play's snapshot frames the interaction and the drawing.
    init(core: RippleClockworkExperienceCore, guideStarted: Bool) throws {
        let level: RippleClockworkLevel = core.play.level
        let tier0: ClockLook = try ClockLookTable.standard.tier(Self.tier)
        let snapshot: ClockSceneSnapshot = try RippleClockworkSceneCompiler.compile(
            level, settings: core.playState.settings, tick: Self.sceneTick, tier: Self.tier)
        let sheet: ClockRippleSheet = try ClockRippleSheet.build(level: level, settings: core.playState.settings,
                                                                 tick: snapshot.tick, look: tier0, snapshot: snapshot)
        let interaction: RippleClockworkInteraction = RippleClockworkInteraction(level: level, snapshot: snapshot)
        let log: ClockOutputLog = ClockOutputLog()
        let handler: @MainActor (ClockInteractionOutput) -> Void = { (output: ClockInteractionOutput) in
            log.record(output)
        }
        let inputView: RippleClockworkInputView = RippleClockworkInputView(interaction: interaction, handler: handler)
        inputView.frame = Self.viewFrame
        inputView.layoutIfNeeded()
        let announced: ClockGuideLog = ClockGuideLog()
        let panel: RippleClockworkGuideView = RippleClockworkGuideView()
        panel.announcer = { (text: String) in announced.announcements.append(text) }
        panel.frame = Self.guideFrame
        panel.layoutIfNeeded()
        let lit: RippleClockworkLitDrawing = RippleClockworkLitDrawing(snapshot: snapshot, sheet: sheet, look: tier0,
                                                                       reduceFlashing: false)
        lit.camera = interaction.camera
        self.core = core
        self.view = inputView
        self.guide = panel
        self.outputs = log
        self.guideLog = announced
        self.drawing = lit
        self.look = tier0
        self.renderHost = try RenderHost(scene: lit)
        self.tick = core.playState.lastTick + 1
        self.tutorialStep = core.progress.tutorialStep
        self.guideStarted = guideStarted
        try sync()
    }

    // MARK: Presenter

    /// The engine's action for a play action of the input view.
    static func experienceAction(_ move: RippleClockworkAction) -> ExperienceAction {
        switch move {
        case .turn(let dial, let by, let tick):
            return ExperienceAction(control: "dial.turn", values: [Double(dial), Double(by)], step: tick)
        case .set(let dial, let step, let tick):
            return ExperienceAction(control: "dial.set", values: [Double(dial), Double(step)], step: tick)
        case .shift(let selector, let by, let tick):
            return ExperienceAction(control: "selector.shift", values: [Double(selector), Double(by)], step: tick)
        case .undo(let tick):
            return ExperienceAction(control: "play.undo", step: tick)
        case .redo(let tick):
            return ExperienceAction(control: "play.redo", step: tick)
        case .restart(let tick):
            return ExperienceAction(control: "play.restart", step: tick)
        case .commit(let tick):
            return ExperienceAction(control: "play.commit", step: tick)
        }
    }

    /// Delivers every output of the input view not yet drained, in order, then updates the view and the panel.
    func drain() throws {
        while drained < outputs.outputs.count {
            let output: ClockInteractionOutput = outputs.outputs[drained]
            drained += 1
            present(output)
            for move in output.actions { _ = apply(move) }
        }
        try sync()
    }

    /// Applies one play action to the core. An accepted action clears the refusal text and advances the tutorial;
    /// a refusal of the play's rules is reported through `RippleClockworkInteraction.rejected(_:action:state:)`.
    @discardableResult
    func apply(_ move: RippleClockworkAction) -> ActionResult {
        let result: ActionResult = core.apply(Self.experienceAction(move))
        lastCode = result.code
        if result.isAccepted {
            refusalText = nil
            advanceTutorial(after: move)
            tick = core.playState.lastTick + 1
            return result
        }
        // The core refused without a change, so the same play refuses the same action with the typed reason.
        var probe: RippleClockworkPlay = core.play
        if case .failure(let rejected) = probe.apply(move) {
            present(view.interaction.rejected(rejected, action: move, state: core.playState))
        }
        return result
    }

    /// Applies a control that is not a play action (level, watching, settings) at the current tick, then updates.
    @discardableResult
    func act(_ control: String, _ values: [Double] = []) throws -> ActionResult {
        let result: ActionResult = core.apply(ExperienceAction(control: control, values: values, step: tick))
        lastCode = result.code
        if result.isAccepted { refusalText = nil }
        try sync()
        return result
    }

    /// Shows a refusal text (for example a locked level's) on the status line, which announces it.
    func showRefusal(_ text: String) {
        refusalText = text
        showGuide()
    }

    /// Records the cues and takes the announcement of `output` as the status text.
    func present(_ output: ClockInteractionOutput) {
        for item in output.feedback {
            switch item {
            case .cue(let cue, gear: let gear):
                cues.append("\(cue.rawValue)@\(gear ?? -1)")
            case .announce(let text):
                refusalText = text
            }
        }
    }

    /// The tutorial events of R03-G02-07 (`ClockTutorial.event(for:)`): an accepted turn, set or shift completes step
    /// `turn`; a solve of rc-001 completes step `check`. Other actions complete nothing.
    func advanceTutorial(after move: RippleClockworkAction) {
        switch move {
        case .turn, .set, .shift:
            if tutorialStep == 0 { tutorialStep = 1 }
        case .commit:
            if tutorialStep == 1, core.levelID == "rc-001", core.playState.status == .solved { tutorialStep = 2 }
        case .undo, .redo, .restart:
            break
        }
    }

    /// Hands the view the preview snapshot, the play state and the next tick, and refreshes the panel.
    func sync() throws {
        let settings: ClockSettings = view.interaction.previewSettings(core.playState)
        let snapshot: ClockSceneSnapshot = try RippleClockworkSceneCompiler.compile(
            core.play.level, settings: settings, tick: Self.sceneTick, tier: Self.tier)
        view.update(snapshot: snapshot, state: core.playState, tick: tick)
        showGuide()
    }

    /// Shows the refusal, watching or status sentence over the tutorial instruction once the panel is presented.
    func showGuide() {
        guard guideStarted else { return }
        let enabled: Bool = core.settings.tutorial
        let instruction: String? = ClockTutorial.instruction(progress: ClockTutorial.restore(step: tutorialStep),
                                                             levelID: core.levelID, enabled: enabled)
        let card: String? = ClockTutorial.ideaCard(levelID: core.levelID, progress: core.progress, enabled: enabled)
        let status: String? = RippleClockworkCore.ClockFeedback.sentence(for: core.playState.status)
        let feedback: String? = refusalText ?? core.watchText ?? status
        guide.show(instruction: instruction, card: card, feedback: feedback)
    }

    // MARK: Checkpoint values

    /// The state digest of the core as the engine computes it (domain the experience id).
    func coreDigest() throws -> String {
        var builder: DigestBuilder = DigestBuilder(domain: RippleClockworkSessionTests.experienceID)
        try core.writeDigest(into: &builder)
        return builder.finish().hex
    }

    /// The SHA-256 hex of the RGBA bytes of the 128 × 128 lit frame of what the player sees now.
    func frameDigest(_ label: String) throws -> String {
        let level: RippleClockworkLevel
        let settings: ClockSettings
        var gear: Int? = nil
        if let watching = core.watchState {
            level = watching.play.level
            settings = watching.play.state.settings
        } else {
            level = core.play.level
            settings = view.interaction.previewSettings(core.playState)
            if let selection = view.interaction.selection, selection >= 0, selection < level.gears.count {
                gear = selection
            }
        }
        let snapshot: ClockSceneSnapshot = try RippleClockworkSceneCompiler.compile(
            level, settings: settings, tick: Self.sceneTick, tier: Self.tier)
        let sheet: ClockRippleSheet = try ClockRippleSheet.build(level: level, settings: settings,
                                                                 tick: snapshot.tick, look: look, snapshot: snapshot)
        drawing.update(snapshot: snapshot, sheet: sheet)
        drawing.camera = view.interaction.camera
        drawing.setHighlight(gear: gear, gain: RippleClockworkInputSettings.standard.highlightGain)
        let image: StillImage = try renderHost.renderOffscreen(width: Self.frameSize, height: Self.frameSize,
                                                               time: 0)
        #expect(drawing.fallbackReason == nil, "\(label): \(drawing.fallbackReason ?? "")")
        #expect(drawing.sheetReason == nil, "\(label): \(drawing.sheetReason ?? "")")
        #expect(renderHost.lastError == nil, "\(label): \(String(describing: renderHost.lastError))")
        #expect(image.width == Self.frameSize && image.height == Self.frameSize, "\(label): frame size")
        return StableHash.sha256Hex(image.rgba)
    }

    /// The status label's spoken text (its text; `UILabel.accessibilityLabel` is nil outside VoiceOver) and every
    /// gear element's label and value.
    func accessibilityValue() -> String {
        let label: UILabel = guide.label
        let status: String = label.isHidden ? "" : (label.text ?? "")
        var text: String = "status: \(status)"
        for element in view.objectElements {
            text += " | \(element.accessibilityLabel ?? ""): \(element.accessibilityValue ?? "")"
        }
        return text
    }

    /// The checkpoint `name` of the current state.
    func checkpoint(_ name: String) throws -> SessionCheckpoint {
        let checkpoint: SessionCheckpoint = SessionCheckpoint(name: name, core: try coreDigest(),
                                                              frame: try frameDigest(name),
                                                              accessibility: accessibilityValue())
        print("PROBE session \(name) core=\(checkpoint.core.prefix(12)) frame=\(checkpoint.frame.prefix(12)) "
              + "code=\(lastCode) a11y=\"\(checkpoint.accessibility)\"")
        return checkpoint
    }

    /// Destroys the render host and checks that no GPU object leaked and no lit part or sheet is left.
    func finish(_ label: String) {
        RippleClockworkLitStillTests.finish(renderHost, label)
        #expect(drawing.gpuParts == 0, "\(label): \(drawing.gpuParts) lit parts left")
        #expect(!drawing.gpuSheet, "\(label): the sheet renderer is left")
    }
}

@Suite(.serialized) @MainActor struct RippleClockworkSessionTests {
    /// The experience id the engine uses as the digest domain (`ClockSaveStates.experienceID` of the Scene tests).
    static let experienceID: String = "r03-g02.ripple-clockwork"
    /// The seed of the session (the game is seed-independent; the catalog is bundled).
    static let seed: UInt64 = 0
    /// The session's level.
    static let levelID: String = "rc-001"
    /// The locked level opened at the stale-tick checkpoint (catalog number 2).
    static let lockedNumber: Int = 2
    /// The 12 checkpoints of clarification 3, in order.
    static let names: [String] = ["fresh", "tutorial-1", "stale-tick", "touch-turn", "voiceover-set",
                                  "blocked-commit", "undo", "solving-commit", "save", "restore", "watch-start",
                                  "watch-end"]
    /// The most `watch.step` actions tried (a kept solution holds at most 64 actions).
    static let maxWatchSteps: Int = 80
    /// The twist of the touch turn: moves of `twistArc` step travels each (RippleClockworkInputTests: 2.25 travels).
    static let twistMoves: Int = 6
    /// The tangential arc of one twist move, in step travels.
    static let twistArc: Double = 0.375
    /// The source fixture written with `VC_WRITE_GOLDENS=1`.
    static let fixtureSource: URL = RegressionFixtures.sourceURL(testFile: #filePath,
                                                                 name: RegressionFixtures.sessionTranscriptName)

    // MARK: - Helpers

    /// The code of a rule refusal as `ActionResult.code` gives it.
    static func rule(_ code: String) -> String {
        "action.rule." + code
    }

    /// The pinned transcript from the test bundle.
    /// A missing fixture records "Fixtures/session-transcript.json is not in the test bundle" and throws
    /// `CocoaError(.fileNoSuchFile)`, as before the shared helper.
    static func pinnedTranscript() throws -> SessionTranscript {
        do {
            return try RegressionFixtures.pinnedTranscript(bundle: Bundle.module)
        } catch let missing as RegressionFixtureError {
            Issue.record(Comment(rawValue: missing.description))
            throw CocoaError(.fileNoSuchFile)
        }
    }

    /// Writes `checkpoints` to the source fixture with the shared encoder (sorted keys, schema 1, a final newline).
    static func write(_ checkpoints: [SessionCheckpoint]) throws {
        try RegressionFixtures.write(SessionTranscript(checkpoints: checkpoints), to: fixtureSource)
        print("PROBE session-transcript written=\(fixtureSource.lastPathComponent) checkpoints=\(checkpoints.count)")
    }

    /// Selects gear `gear` with Tab (at most one press per gear, so a gear that cannot be chosen stops the loop).
    static func selectGear(_ gear: Int, on host: RippleClockworkSessionHost) throws {
        var presses: Int = 0
        let limit: Int = host.core.play.level.gears.count + 1
        while host.view.interaction.selection != gear && presses < limit {
            host.view.perform(.nextGear)
            presses += 1
        }
        try host.drain()
        #expect(host.view.interaction.selection == gear, "gear \(gear) is not selectable with Tab")
    }

    /// Plays witness move `move` of `level` with the keys: the gear of its dial, → or ← per step, Return; or the gear
    /// of its selector, ↑ or ↓ per place (a dial control below the dial count, else a selector, as the replay maps it).
    static func playWitnessMove(_ move: ClockMove, level: RippleClockworkLevel,
                                on host: RippleClockworkSessionHost) throws {
        let dials: Int = level.dials.count
        let isDial: Bool = move.control < dials
        let gear: Int = isDial ? level.dials[move.control].gear : level.ratios[move.control - dials].gear
        try selectGear(gear, on: host)
        let movesBefore: Int = host.core.playState.movesSpent
        var pressed: Int = 0
        while pressed < abs(move.delta) {
            if isDial {
                host.view.perform(move.delta > 0 ? .pendingUp : .pendingDown)
            } else {
                host.view.perform(move.delta > 0 ? .faster : .slower)
            }
            pressed += 1
        }
        if isDial { host.view.perform(.apply) }
        try host.drain()
        #expect(host.lastCode == "accepted", "witness move \(move.control) \(move.delta): \(host.lastCode)")
        let spent: Int = isDial ? 1 : abs(move.delta)
        #expect(host.core.playState.movesSpent == movesBefore + spent,
                "witness move \(move.control) \(move.delta): moves \(host.core.playState.movesSpent)")
    }

    // MARK: - T-R03G0209-017 (FR-007; SC-004)

    @Test func sessionMatchesThePinnedTranscript() async throws {
        let curriculum: ClockCurriculum = try ClockCurriculum.load()
        let entry: ClockCurriculumEntry = try RippleClockworkLitStillTests.entry(Self.levelID, in: curriculum)
        var session: [SessionCheckpoint] = []

        // 1. fresh: the prepared core, the composed host; the tutorial is not presented yet.
        let prepared: RippleClockworkExperienceCore = try await RippleClockworkExperienceCore.prepare(seed: Self.seed)
        var host: RippleClockworkSessionHost = try RippleClockworkSessionHost(core: prepared, guideStarted: false)
        #expect(host.core.levelID == Self.levelID, "the session opens \(host.core.levelID)")
        #expect(host.core.playState.status == .playing && host.core.playState.movesSpent == 0, "fresh play")
        #expect(host.guide.shownText == nil, "fresh: the panel shows nothing yet")
        let gears: [Int] = RippleClockworkInputTests.controllableGears(entry.level)
        #expect(host.view.objectElements.count == gears.count, "fresh: one element per controllable gear")
        session.append(try host.checkpoint("fresh"))

        // 2. tutorial-1: the panel shows and announces step 1 of the tutorial ("turn").
        host.guideStarted = true
        host.showGuide()
        let turnText: String = ClockTutorial.text(stepID: "turn")
        #expect(host.guide.shownText == turnText, "tutorial-1: \(host.guide.shownText ?? "nil")")
        #expect(host.guideLog.announcements.last == turnText, "tutorial-1: the instruction is announced")
        session.append(try host.checkpoint("tutorial-1"))

        // 3. stale-tick (A4): a turn older than the play's last tick is refused with the digest unchanged; the
        // refusal reaches the player as its cue only (staleTick has no spoken text, research D9 of R03-G02-06). The
        // locked rc-002 is then refused, digest unchanged, and its text is shown and announced.
        let digestBeforeStale: String = try host.coreDigest()
        let saveBeforeStale: RippleClockworkSave = host.core.save
        let cuesBefore: Int = host.cues.count
        let staleMove: RippleClockworkAction = .turn(dial: 0, by: 1, tick: host.core.playState.lastTick - 1)
        let stale: ActionResult = host.apply(staleMove)
        try host.drain()
        #expect(stale.code == Self.rule("r03-g02.staleTick"), "stale-tick: \(stale.code)")
        #expect(try host.coreDigest() == digestBeforeStale, "stale-tick: the digest changed")
        #expect(host.core.save == saveBeforeStale, "stale-tick: the save changed")
        let staleCue: String = "\(RejectCue.none.rawValue)@\(entry.level.dials[0].gear)"
        #expect(host.cues.count == cuesBefore + 1 && host.cues.last == staleCue,
                "stale-tick: the refusal's cue was not delivered: \(host.cues)")
        #expect(host.guide.shownText == turnText, "stale-tick: the stale tick shows no text")
        let locked: ActionResult = try host.act("level.open", [Double(Self.lockedNumber)])
        #expect(locked.code == Self.rule("r03-g02.locked"), "stale-tick: level.open 2 gave \(locked.code)")
        #expect(try host.coreDigest() == digestBeforeStale, "stale-tick: the locked refusal changed the digest")
        #expect(host.core.save == saveBeforeStale, "stale-tick: the locked refusal changed the save")
        let lockedID: String = RippleClockworkPersistenceStillTests.id(Self.lockedNumber)
        if case .failure(let refusal) = host.core.progress.open(lockedID) {
            host.showRefusal(refusal.text)
            #expect(host.guideLog.announcements.last == refusal.text, "stale-tick: the refusal is announced")
            #expect(host.guide.shownText == refusal.text, "stale-tick: the refusal is shown")
        } else {
            Issue.record("stale-tick: \(lockedID) opens on a fresh progress")
        }
        session.append(try host.checkpoint("stale-tick"))

        // 4. touch-turn: a synthetic twist on ring 0 (gear 0 carries dial 0) through the view's internal handler,
        // as RippleClockworkInputTests drives it: one accepted turn of dial 0.
        let shown: ClockSceneSnapshot = try RippleClockworkSceneCompiler.compile(
            entry.level, settings: host.view.interaction.previewSettings(host.core.playState),
            tick: RippleClockworkSessionHost.sceneTick, tier: RippleClockworkSessionHost.tier)
        let fixture: RippleClockworkInputTests.Fixture = RippleClockworkInputTests.Fixture(
            level: entry.level, state: host.core.playState, snapshot: shown,
            pickables: RippleClockworkPicking.pickables(level: entry.level, snapshot: shown))
        let camera: OrbitCamera = host.view.interaction.camera
        let touch: (touch: Vec2, twist: RingTwist) = try #require(RippleClockworkInputTests.ringTouch(fixture, gear: 0,
                                                                                                    camera: camera))
        let arc: Double = RippleClockworkInputSettings.standard.stepTravel * Self.twistArc
        let twist: (events: [PointerEvent], travel: Double) = RippleClockworkInputTests.twistDrag(
            from: touch.touch, twist: touch.twist, arc: arc, moves: Self.twistMoves)
        let outputsBeforeDrag: Int = host.outputs.outputs.count
        for event in twist.events {
            host.view.send(event)
        }
        var dragActions: [RippleClockworkAction] = []
        for index in outputsBeforeDrag..<host.outputs.outputs.count {
            dragActions.append(contentsOf: host.outputs.outputs[index].actions)
        }
        try host.drain()
        #expect(dragActions.count == 1, "touch-turn: the twist gave \(dragActions)")
        if let first = dragActions.first, case .turn(let dial, let by, _) = first {
            #expect(dial == 0 && by != 0, "touch-turn: \(first)")
        } else {
            Issue.record("touch-turn: the twist sent no turn: \(dragActions)")
        }
        #expect(host.lastCode == "accepted", "touch-turn: \(host.lastCode)")
        #expect(host.core.playState.movesSpent == 1, "touch-turn: moves \(host.core.playState.movesSpent)")
        #expect(host.guide.shownText == ClockTutorial.text(stepID: "check"), "touch-turn: the tutorial advances")
        session.append(try host.checkpoint("touch-turn"))

        // 5. voiceover-set: increment gear 0's element once and activate it: one accepted turn of dial 0 by +1.
        var gearElement: UIAccessibilityElement? = nil
        for element in host.view.objectElements where element.accessibilityIdentifier == "scene-object-0" {
            gearElement = element
        }
        let element: UIAccessibilityElement = try #require(gearElement)
        let stepsBeforeVoiceOver: [Int] = host.core.playState.settings.dialSteps
        element.accessibilityIncrement()
        _ = element.accessibilityActivate()
        try host.drain()
        let wantVoiceOver: Int = (stepsBeforeVoiceOver[0] + 1) % entry.level.dials[0].steps
        #expect(host.lastCode == "accepted", "voiceover-set: \(host.lastCode)")
        #expect(host.core.playState.settings.dialSteps[0] == wantVoiceOver,
                "voiceover-set: \(host.core.playState.settings.dialSteps)")
        #expect(host.core.playState.movesSpent == 2, "voiceover-set: moves \(host.core.playState.movesSpent)")
        session.append(try host.checkpoint("voiceover-set"))

        // 6. blocked-commit: Check (Space) commits a setting that does not solve: the play is blocked.
        #expect(host.core.playState.settings != entry.target, "blocked-commit: the script reached the witness early")
        host.view.perform(.check)
        try host.drain()
        var blocked: Bool = false
        if case .blocked = host.core.playState.status { blocked = true }
        #expect(host.lastCode == "accepted", "blocked-commit: \(host.lastCode)")
        #expect(blocked, "blocked-commit: the status is \(host.core.playState.status)")
        session.append(try host.checkpoint("blocked-commit"))

        // 7. undo: ⌘Z undoes the commit; the play is playing again with the same settings and moves.
        let settingsBeforeUndo: ClockSettings = host.core.playState.settings
        host.view.perform(.undo)
        try host.drain()
        #expect(host.lastCode == "accepted", "undo: \(host.lastCode)")
        #expect(host.core.playState.status == .playing, "undo: the status is \(host.core.playState.status)")
        #expect(host.core.playState.settings == settingsBeforeUndo && host.core.playState.movesSpent == 2, "undo")
        session.append(try host.checkpoint("undo"))

        // 8. solving-commit: ⌘R (free) back to the start, rc-001's catalog witness move by move with the keys, then
        // Check: rc-001 is solved and its solution (the witness and the commit) is kept.
        host.view.perform(.restart)
        try host.drain()
        #expect(host.lastCode == "accepted", "solving-commit: restart \(host.lastCode)")
        #expect(host.core.playState.movesSpent == 0, "solving-commit: the restart kept moves")
        #expect(host.core.playState.settings == entry.level.startSettings, "solving-commit: not at the start")
        for move in entry.moves {
            try Self.playWitnessMove(move, level: entry.level, on: host)
        }
        #expect(host.core.playState.settings == entry.target, "solving-commit: \(host.core.playState.settings)")
        host.view.perform(.check)
        try host.drain()
        #expect(host.lastCode == "accepted", "solving-commit: \(host.lastCode)")
        #expect(host.core.playState.status == .solved, "solving-commit: the status is \(host.core.playState.status)")
        #expect(host.core.progress.solved.contains(Self.levelID), "solving-commit: the solve is recorded")
        let kept: ClockKeptSolution? = host.core.keptSolution(level: Self.levelID)
        #expect(kept != nil, "solving-commit: no kept solution")
        #expect(kept?.moves == entry.moveCount && kept?.actions.count == entry.moves.count + 1,
                "solving-commit: kept \(String(describing: kept))")
        #expect(host.core.outcome?.code == RippleClockworkExperienceCore.solvedCode, "solving-commit: outcome")
        session.append(try host.checkpoint("solving-commit"))

        // 9. save: the canonical save bytes of the solved session.
        let payload: Data = try host.core.snapshotPayload()
        let savedDigest: String = try host.coreDigest()
        let saved: RippleClockworkSave = host.core.save
        #expect(payload == saved.encoded(), "save: the payload is the canonical save")
        session.append(try host.checkpoint("save"))

        // 10. restore: the save decoded into a new core, shown by a new input view, panel and drawing.
        host.finish("session before restore")
        let restored: RippleClockworkExperienceCore = try RippleClockworkExperienceCore.restore(payload: payload,
                                                                                                seed: Self.seed)
        host = try RippleClockworkSessionHost(core: restored, guideStarted: true)
        #expect(try host.coreDigest() == savedDigest, "restore: the digest differs from the saved one")
        #expect(host.core.save == saved, "restore: the restored save differs")
        #expect(host.core.dropped == 0, "restore: \(host.core.dropped) kept solutions dropped")
        #expect(host.core.watchPosition == nil, "restore: watching was restored")
        #expect(host.view.interaction.selection == nil, "restore: the new view has no selection")
        session.append(try host.checkpoint("restore"))

        // 11. watch-start: the kept solution of rc-001 on a fresh copy, position 0.
        let started: ActionResult = try host.act("watch.start", [1])
        #expect(started.isAccepted, "watch-start: \(started.code)")
        let count: Int = host.core.watchPosition?.count ?? -1
        #expect(count == entry.moves.count + 1, "watch-start: the kept solution holds \(count) actions")
        #expect(host.core.watchText == "Step 0 of \(count)", "watch-start: \(host.core.watchText ?? "nil")")
        #expect(host.guide.shownText == host.core.watchText, "watch-start: the status shows the watching text")
        #expect(try host.coreDigest() == savedDigest, "watch-start: watching changed the digest")
        session.append(try host.checkpoint("watch-start"))

        // 12. watch-end: step to the end (the next step is refused watch-end, digest unchanged), then stop.
        var steps: Int = 0
        var ended: Bool = false
        while steps < Self.maxWatchSteps {
            let before: String = try host.coreDigest()
            let stepped: ActionResult = try host.act("watch.step")
            if stepped.isAccepted {
                steps += 1
                continue
            }
            #expect(stepped.code == Self.rule("r03-g02.watch-end"), "watch-end: step \(steps + 1): \(stepped.code)")
            #expect(try host.coreDigest() == before, "watch-end: the refused step changed the digest")
            ended = true
            break
        }
        #expect(ended, "watch-end: watching did not end within \(Self.maxWatchSteps) steps")
        #expect(steps == count, "watch-end: \(steps) steps of \(count)")
        #expect(host.core.watchText == "Step \(count) of \(count)", "watch-end: \(host.core.watchText ?? "nil")")
        let watched: RippleClockworkState? = host.core.watchState?.play.state
        #expect(watched?.status == .solved, "watch-end: the watched copy is not solved")
        #expect(watched?.settings == saved.play.settings, "watch-end: the watched settings differ from the solve")
        let digestWhileWatching: String = try host.coreDigest()
        let stopped: ActionResult = try host.act("watch.stop")
        #expect(stopped.isAccepted, "watch-end: watch.stop gave \(stopped.code)")
        #expect(host.core.watchPosition == nil, "watch-end: still watching after watch.stop")
        #expect(try host.coreDigest() == digestWhileWatching && digestWhileWatching == savedDigest,
                "watch-end: watching changed the digest")
        #expect(host.core.save == saved, "watch-end: watching changed the save")
        session.append(try host.checkpoint("watch-end"))
        host.finish("session after restore")

        // The transcript: 12 named checkpoints in order, compared (or written with VC_WRITE_GOLDENS=1, then failed).
        var names: [String] = []
        for checkpoint in session { names.append(checkpoint.name) }
        #expect(names == Self.names, "the session ran \(names)")
        if RegressionFixtures.writingGoldens {
            try Self.write(session)
            Issue.record("session-transcript.json was written (VC_WRITE_GOLDENS=1); run again without it to compare")
            return
        }
        let pinned: SessionTranscript = try Self.pinnedTranscript()
        let differences: [String] = SessionTranscript.differences(session, pinned: pinned, names: Self.names)
        for difference in differences {
            Issue.record(Comment(rawValue: difference))
        }
    }
}
#endif
