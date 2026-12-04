// PrismSymphonySessionTests — feature R03-G03-09 T-R03G0309-019 (agent I) (FR-R03G0309-007; SC-R03G0309-004; US3;
// clarification 3; analysis amendment A1; data-model.md §Session transcript). One scripted session on one simulator
// host joins the input view (`PrismSymphonyInputView`), the experience core (`PrismSymphonyExperienceCore`, seed 0,
// ps-001), the guide panel (`PrismSymphonyGuideView`, the status line) and the lit drawing
// (`PrismSymphonyLitDrawing`, tier 0, beat 0, the interaction's camera) and runs 12 checkpoints in this order, as
// Ripple Clockwork's session of R03-G02-09:
//   fresh, tutorial-1, stale-tick, touch-turn, voiceover-set, blocked-commit, undo, solving-commit, save, restore,
//   watch-start, watch-end.
// The host plays the presenter's part (no presenter before X-R03-G03): every output of the input view is drained in
// order, its actions are applied to the core as `ExperienceAction`s (`prism.turn`, `prism.set`, `play.undo`,
// `play.redo`, `play.restart`, `play.commit`), a refusal of the rules is turned into feedback with
// `PrismSymphonyInteraction.rejected(_:action:state:)` (cue, then the announcement when the reason has one), and the
// view is updated with the preview snapshot, the play state and the next tick. The status line shows, by priority,
// the last refusal text, the watching text ("Step p of n") or `PrismGuideFeedback.sentence(for:level:settings:)` of
// the play status (Core), over the idea card and the tutorial instruction (`PrismTutorial.instruction`) once the
// panel has been presented.
// Script notes (A1): the stale tick (lastTick − 1) is refused silently by design (cue `none`, no text, R03-G03-06), so
// the stale-tick checkpoint also opens the locked ps-002, refused `r03-g03.locked` with its text shown and announced.
// The touch turn is a synthetic twist on prism 0 through the view's internal `send(_:)` (3 tangential moves of 0.375
// step travels, as the twist of `PrismSymphonyInputTests` but shorter, so one place); the VoiceOver set is two
// increments and one activation of prism 0's element (a pending count of 2 is sent as one `set`); the solving commit
// restarts (⌘R, free) and plays ps-001's catalog turns with the keys (Tab to the prism, → or ←, Return), then Check.
// At each checkpoint the session records, with the shared `SessionCheckpoint` (VisualCoreTestSupport):
//   - core: the state digest hex (`writeDigest` into a `DigestBuilder` with the experience id
//     "r03-g03.prism-symphony" as domain, as `PrismSymphonySaveTests` computes it);
//   - frame: the SHA-256 hex of the RGBA bytes of a 128 × 128 lit frame of what the player sees (the preview settings
//     with the selection highlighted at `highlightGain`, or the watched copy while watching);
//   - accessibility: "status: <the status label's text>" and, per prism element of the input view (ids below the
//     ring base 100), " | <label>: <accessibility value>".
// The checkpoints are compared with `Fixtures/session-transcript.json` (loaded through `RegressionFixtures`) by
// `SessionTranscript.differences` (one message per difference, naming the checkpoint); with `VC_WRITE_GOLDENS=1` the
// transcript is written with `RegressionFixtures.write` to the source fixture (`RegressionFixtures.sourceURL` of
// #filePath) and the test then fails on purpose, so a written run is never a pass. Refused actions (a stale tick, a
// locked level, a step past the end of watching) leave the digest unchanged. Every host is destroyed with no leaked
// GPU object and no lit part left. No clock, no random source, no wall-clock assertion. Explicit types, plain loops.
#if os(iOS)
import Foundation
import PrismSymphonyCore
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreSimulation
import VisualCoreTestSupport
@testable import PrismSymphonyExperience
@testable import PrismSymphonyScene

/// The input view, the experience core, the guide panel and the lit drawing of one session (test only). The host
/// does what the presenter will do: drain the view's outputs, apply their actions to the core, report refusals and
/// update the view, the status line and the drawing.
@MainActor final class PrismSymphonySessionHost {
    /// The phone viewport of the input view, points (the viewport of PrismSymphonyInputTests).
    static let viewFrame: CGRect = CGRect(x: 0, y: 0, width: 390, height: 844)
    /// The guide panel's frame, points.
    static let guideFrame: CGRect = CGRect(x: 0, y: 0, width: 390, height: 240)
    /// The frame edge in pixels (clarification 3).
    static let frameSize: Int = 128
    /// The beat of every drawn frame (clarification 3).
    static let beat: Int = 0
    /// The quality tier of every drawn frame (the richest look).
    static let tier: Int = 0
    /// The first ring control id: prism elements have ids below it.
    static let ringBase: Int = PrismSymphonyPicking.ringBase
    /// The identifier prefix of the input view's object elements.
    static let elementPrefix: String = "scene-object-"

    private(set) var core: PrismSymphonyExperienceCore
    let view: PrismSymphonyInputView
    let guide: PrismSymphonyGuideView
    let outputs: PrismOutputLog
    let guideLog: PrismGuideLog
    let drawing: PrismSymphonyLitDrawing
    let renderHost: RenderHost
    let look: PrismLook
    /// The tick of the next play action (the play's last tick + 1).
    private(set) var tick: Int
    /// The tutorial step shown (0 turn, 1 check, 2 back, 3 free), from the core's progress and the accepted events.
    private(set) var tutorialStep: Int
    /// Whether the tutorial and status panel has been presented.
    var guideStarted: Bool
    /// The text of the last refusal, shown until the next accepted action.
    private(set) var refusalText: String?
    /// The cues of every refusal, "<cue>@<prism or -1>", in order.
    private(set) var cues: [String] = []
    /// The result code of the last action applied.
    private(set) var lastCode: String = "accepted"
    /// The outputs of `outputs` already drained.
    private var drained: Int = 0

    /// A host over `core` at its play: the play's snapshot frames the interaction and the drawing.
    init(core: PrismSymphonyExperienceCore, guideStarted: Bool) throws {
        let level: PrismSymphonyLevel = core.play.level
        let tier0: PrismLook = try PrismLookTable.standard.tier(Self.tier)
        let snapshot: PrismSceneSnapshot = try PrismSymphonySceneCompiler.compile(
            level, settings: core.playState.settings, tier: Self.tier)
        let log: PrismOutputLog = PrismOutputLog()
        let inputView: PrismSymphonyInputView = PrismSymphonyInputView()
        inputView.frame = Self.viewFrame
        inputView.layoutIfNeeded()
        inputView.onOutput = { (output: PrismInteractionOutput) in
            log.record(output)
        }
        let announced: PrismGuideLog = PrismGuideLog()
        let panel: PrismSymphonyGuideView = PrismSymphonyGuideView()
        panel.announcer = { (text: String) in announced.announcements.append(text) }
        panel.frame = Self.guideFrame
        panel.layoutIfNeeded()
        let lit: PrismSymphonyLitDrawing = PrismSymphonyLitDrawing(snapshot: snapshot, level: level,
                                                                   settings: core.playState.settings, look: tier0,
                                                                   reduceFlashing: false)
        lit.setBeat(Self.beat)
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
        lit.camera = inputView.interaction?.camera
    }

    // MARK: Presenter

    /// The engine's action for a play action of the input view.
    static func experienceAction(_ move: PrismSymphonyAction) -> ExperienceAction {
        switch move {
        case .turn(let prism, let by, let tick):
            return ExperienceAction(control: "prism.turn", values: [Double(prism), Double(by)], step: tick)
        case .set(let prism, let index, let tick):
            return ExperienceAction(control: "prism.set", values: [Double(prism), Double(index)], step: tick)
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
            let output: PrismInteractionOutput = outputs.outputs[drained]
            drained += 1
            present(output.feedback)
            for move in output.actions { _ = apply(move) }
        }
        try sync()
    }

    /// Applies one play action to the core. An accepted action clears the refusal text and advances the tutorial;
    /// a refusal of the play's rules is reported through `PrismSymphonyInteraction.rejected(_:action:state:)`.
    @discardableResult
    func apply(_ move: PrismSymphonyAction) -> ActionResult {
        let result: ActionResult = core.apply(Self.experienceAction(move))
        lastCode = result.code
        if result.isAccepted {
            refusalText = nil
            advanceTutorial(after: move)
            tick = core.playState.lastTick + 1
            return result
        }
        // The core refused without a change, so the same play refuses the same action with the typed reason.
        var probe: PrismSymphonyPlay = core.play
        if case .failure(let rejected) = probe.apply(move), let interaction = view.interaction {
            present(interaction.rejected(rejected.reason, action: move, state: core.playState))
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

    /// Records the cues and takes the announcement of `feedback` as the status text.
    func present(_ feedback: [PrismFeedback]) {
        for item in feedback {
            switch item {
            case .cue(let cue, prism: let prism):
                cues.append("\(cue.rawValue)@\(prism ?? -1)")
            case .announce(let text):
                refusalText = text
            }
        }
    }

    /// The tutorial events of R03-G03-07 (`PrismTutorial.event(for:)`): an accepted turn or set completes step
    /// `turn`; a solve of ps-001 completes step `check`. Other actions complete nothing.
    func advanceTutorial(after move: PrismSymphonyAction) {
        switch move {
        case .turn, .set:
            if tutorialStep == 0 { tutorialStep = 1 }
        case .commit:
            if tutorialStep == 1, core.levelID == "ps-001", core.playState.status == .solved { tutorialStep = 2 }
        case .undo, .redo, .restart:
            break
        }
    }

    /// Hands the view the preview snapshot, the play state and the next tick, and refreshes the panel.
    func sync() throws {
        let state: PrismSymphonyState = core.playState
        let settings: PrismSettings = view.interaction?.previewSettings(state) ?? state.settings
        let snapshot: PrismSceneSnapshot = try PrismSymphonySceneCompiler.compile(core.play.level, settings: settings,
                                                                                tier: Self.tier)
        view.update(level: core.play.level, snapshot: snapshot, state: state, tick: tick)
        showGuide()
    }

    /// Shows the refusal, watching or status sentence over the idea card and the tutorial instruction once the panel
    /// is presented.
    func showGuide() {
        guard guideStarted else { return }
        let enabled: Bool = core.settings.tutorial
        let instruction: String? = PrismTutorial.instruction(progress: PrismTutorial.restore(step: tutorialStep),
                                                             levelID: core.levelID, enabled: enabled)
        let card: String? = PrismTutorial.ideaCard(levelID: core.levelID, progress: core.progress, enabled: enabled)
        let state: PrismSymphonyState = core.playState
        let status: String? = PrismGuideFeedback.sentence(for: state.status, level: core.play.level,
                                                          settings: state.settings)
        let feedback: String? = refusalText ?? core.watchText ?? status
        guide.show(instruction: instruction, card: card, feedback: feedback)
    }

    // MARK: Checkpoint values

    /// The state digest of the core as the engine computes it (domain the experience id).
    func coreDigest() throws -> String {
        var builder: DigestBuilder = DigestBuilder(domain: PrismSymphonySessionTests.experienceID)
        try core.writeDigest(into: &builder)
        return builder.finish().hex
    }

    /// The SHA-256 hex of the RGBA bytes of the 128 × 128 lit frame of what the player sees now.
    func frameDigest(_ label: String) throws -> String {
        let level: PrismSymphonyLevel
        let settings: PrismSettings
        var selection: PrismSelection? = nil
        if let watching = core.watchState {
            level = watching.play.level
            settings = watching.play.state.settings
        } else {
            level = core.play.level
            settings = view.interaction?.previewSettings(core.playState) ?? core.playState.settings
            selection = view.interaction?.selection
        }
        let snapshot: PrismSceneSnapshot = try PrismSymphonySceneCompiler.compile(level, settings: settings,
                                                                                tier: Self.tier)
        drawing.update(snapshot: snapshot, level: level, settings: settings)
        drawing.camera = view.interaction?.camera
        drawing.setHighlight(selection, gain: PrismSymphonyInputSettings.standard.highlightGain)
        drawing.setBeat(Self.beat)
        let image: StillImage = try renderHost.renderOffscreen(width: Self.frameSize, height: Self.frameSize,
                                                               time: 0)
        #expect(drawing.fallbackReason == nil, "\(label): \(drawing.fallbackReason ?? "")")
        #expect(drawing.coloringReason == nil, "\(label): \(drawing.coloringReason ?? "")")
        #expect(renderHost.lastError == nil, "\(label): \(String(describing: renderHost.lastError))")
        #expect(image.width == Self.frameSize && image.height == Self.frameSize, "\(label): frame size")
        return StableHash.sha256Hex(image.rgba)
    }

    /// The control id of an object element (its identifier "scene-object-<id>"), or nil.
    static func controlID(_ element: UIAccessibilityElement) -> Int? {
        guard let identifier = element.accessibilityIdentifier, identifier.hasPrefix(elementPrefix) else {
            return nil
        }
        return Int(identifier.dropFirst(elementPrefix.count))
    }

    /// The status label's text (its text; `UILabel.accessibilityLabel` is nil outside VoiceOver) and every prism
    /// element's label and value (amendment A1: the guide label plus each prism element).
    func accessibilityValue() -> String {
        let label: UILabel = guide.label
        let status: String = label.isHidden ? "" : (label.text ?? "")
        var text: String = "status: \(status)"
        for element in view.objectElements {
            guard let id = Self.controlID(element), id >= 0, id < Self.ringBase else { continue }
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

    /// Destroys the render host and checks that no GPU object leaked and no lit part is left.
    func finish(_ label: String) {
        PrismSymphonyLitStillTests.finish(renderHost, label)
        #expect(drawing.gpuParts == 0, "\(label): \(drawing.gpuParts) lit parts left")
    }
}

@Suite(.serialized) @MainActor struct PrismSymphonySessionTests {
    /// The experience id the engine uses as the digest domain (`PrismSymphonySaveTests.experienceID`).
    static let experienceID: String = "r03-g03.prism-symphony"
    /// The seed of the session (the game is seed-independent; the catalog is bundled).
    static let seed: UInt64 = 0
    /// The session's level.
    static let levelID: String = "ps-001"
    /// The locked level opened at the stale-tick checkpoint (catalog number 2).
    static let lockedNumber: Int = 2
    /// The 12 checkpoints of clarification 3, in order.
    static let names: [String] = ["fresh", "tutorial-1", "stale-tick", "touch-turn", "voiceover-set",
                                  "blocked-commit", "undo", "solving-commit", "save", "restore", "watch-start",
                                  "watch-end"]
    /// The most `watch.step` actions tried (a kept solution holds at most 64 actions).
    static let maxWatchSteps: Int = 80
    /// The prism of the touch turn and the VoiceOver set (ps-001's first adjustable prism).
    static let scriptPrism: Int = 0
    /// The twist of the touch turn: moves of `twistArc` step travels each (1.125 travels, one place).
    static let twistMoves: Int = 3
    /// The tangential arc of one twist move, in step travels.
    static let twistArc: Double = 0.375
    /// The VoiceOver increments before the activation (a pending count of 2 is sent as one `set`).
    static let voiceOverIncrements: Int = 2

    // MARK: - Helpers

    /// The code of a rule refusal as `ActionResult.code` gives it.
    static func rule(_ code: String) -> String {
        "action.rule." + code
    }

    /// The actions of the outputs of `host` from index `start` on, in order.
    static func actions(of host: PrismSymphonySessionHost, from start: Int) -> [PrismSymphonyAction] {
        var out: [PrismSymphonyAction] = []
        var index: Int = start
        while index < host.outputs.outputs.count {
            out.append(contentsOf: host.outputs.outputs[index].actions)
            index += 1
        }
        return out
    }

    /// Selects adjustable prism `prism` with Tab (at most one press per adjustable prism, so a prism that cannot be
    /// chosen stops the loop).
    static func selectPrism(_ prism: Int, on host: PrismSymphonySessionHost) throws {
        var presses: Int = 0
        let limit: Int = host.core.play.level.adjustablePrisms.count + 1
        while host.view.interaction?.selection != .prism(prism) && presses < limit {
            host.view.perform(.nextPrism)
            presses += 1
        }
        try host.drain()
        #expect(host.view.interaction?.selection == .prism(prism), "prism \(prism) is not selectable with Tab")
    }

    /// Plays catalog turn `move` with the keys: Tab to its prism, → or ←, Return (one `turn`, one move).
    static func playWitnessMove(_ move: PrismMove, on host: PrismSymphonySessionHost) throws {
        try selectPrism(move.prism, on: host)
        let movesBefore: Int = host.core.playState.movesSpent
        host.view.perform(move.delta > 0 ? .pendingUp : .pendingDown)
        host.view.perform(.apply)
        try host.drain()
        #expect(host.lastCode == "accepted", "witness turn \(move.prism) \(move.delta): \(host.lastCode)")
        #expect(host.core.playState.movesSpent == movesBefore + 1,
                "witness turn \(move.prism) \(move.delta): moves \(host.core.playState.movesSpent)")
    }

    // MARK: - T-R03G0309-019 (FR-007; SC-004)

    @Test func sessionMatchesThePinnedTranscript() async throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let entry: PrismCurriculumEntry = try PrismSymphonyLitStillTests.entry(Self.levelID, in: curriculum)
        let prism: Int = Self.scriptPrism
        var session: [SessionCheckpoint] = []

        // 1. fresh: the prepared core, the composed host; the tutorial is not presented yet.
        let prepared: PrismSymphonyExperienceCore = try await PrismSymphonyExperienceCore.prepare(seed: Self.seed)
        var host: PrismSymphonySessionHost = try PrismSymphonySessionHost(core: prepared, guideStarted: false)
        #expect(host.core.levelID == Self.levelID, "the session opens \(host.core.levelID)")
        #expect(host.core.playState.status == .playing && host.core.playState.movesSpent == 0, "fresh play")
        #expect(host.guide.shownText == nil, "fresh: the panel shows nothing yet")
        #expect(entry.level.adjustablePrisms.contains(prism), "fresh: prism \(prism) is adjustable")
        var prismElements: Int = 0
        for element in host.view.objectElements {
            if let id = PrismSymphonySessionHost.controlID(element), id < PrismSymphonySessionHost.ringBase {
                prismElements += 1
            }
        }
        #expect(prismElements == entry.level.prisms.count, "fresh: one element per prism: \(prismElements)")
        session.append(try host.checkpoint("fresh"))

        // 2. tutorial-1: the panel shows and announces step 1 of the tutorial ("turn").
        host.guideStarted = true
        host.showGuide()
        let turnText: String = PrismTutorial.text(stepID: "turn")
        #expect(host.guide.shownText == turnText, "tutorial-1: \(host.guide.shownText ?? "nil")")
        #expect(host.guideLog.announcements.last == turnText, "tutorial-1: the instruction is announced")
        session.append(try host.checkpoint("tutorial-1"))

        // 3. stale-tick (A1): a turn older than the play's last tick is refused with the digest unchanged; the
        // refusal reaches the player as its cue only (staleTick has no spoken text, R03-G03-06). The locked ps-002 is
        // then refused, digest unchanged, and its text is shown and announced.
        let digestBeforeStale: String = try host.coreDigest()
        let saveBeforeStale: PrismSymphonySave = host.core.save
        let cuesBefore: Int = host.cues.count
        let staleMove: PrismSymphonyAction = .turn(prism: prism, by: 1, tick: host.core.playState.lastTick - 1)
        let stale: ActionResult = host.apply(staleMove)
        try host.drain()
        #expect(stale.code == Self.rule("r03-g03.staleTick"), "stale-tick: \(stale.code)")
        #expect(try host.coreDigest() == digestBeforeStale, "stale-tick: the digest changed")
        #expect(host.core.save == saveBeforeStale, "stale-tick: the save changed")
        let staleCue: String = "\(RejectCue.none.rawValue)@\(prism)"
        #expect(host.cues.count == cuesBefore + 1 && host.cues.last == staleCue,
                "stale-tick: the refusal's cue was not delivered: \(host.cues)")
        #expect(host.guide.shownText == turnText, "stale-tick: the stale tick shows no text")
        let locked: ActionResult = try host.act("level.open", [Double(Self.lockedNumber)])
        #expect(locked.code == Self.rule("r03-g03.locked"), "stale-tick: level.open 2 gave \(locked.code)")
        #expect(try host.coreDigest() == digestBeforeStale, "stale-tick: the locked refusal changed the digest")
        #expect(host.core.save == saveBeforeStale, "stale-tick: the locked refusal changed the save")
        let lockedID: String = PrismProgress.id(of: Self.lockedNumber)
        if case .failure(let refusal) = host.core.progress.open(lockedID) {
            host.showRefusal(refusal.text)
            #expect(host.guideLog.announcements.last == refusal.text, "stale-tick: the refusal is announced")
            #expect(host.guide.shownText == refusal.text, "stale-tick: the refusal is shown")
        } else {
            Issue.record("stale-tick: \(lockedID) opens on a fresh progress")
        }
        session.append(try host.checkpoint("stale-tick"))

        // 4. touch-turn: a synthetic twist on prism 0 through the view's internal handler, as
        // PrismSymphonyInputTests drives it: one accepted action on prism 0.
        let interaction: PrismSymphonyInteraction = try #require(host.view.interaction)
        let shown: PrismSceneSnapshot = try PrismSymphonySceneCompiler.compile(
            entry.level, settings: interaction.previewSettings(host.core.playState),
            tier: PrismSymphonySessionHost.tier)
        let fixture: PrismSymphonyInputTests.Fixture = PrismSymphonyInputTests.Fixture(
            level: entry.level, state: host.core.playState, snapshot: shown,
            pickables: PrismSymphonyPicking.pickables(shown))
        let camera: OrbitCamera = interaction.camera
        let touch: (touch: Vec2, twist: RingTwist?) = try #require(PrismSymphonyInputTests.prismTouch(
            fixture, prism: prism, camera: camera))
        let arc: Double = PrismSymphonyInputSettings.standard.stepTravel * Self.twistArc
        let events: [PointerEvent] = PrismSymphonyInputTests.twistDrag(from: touch.touch, twist: touch.twist,
                                                                       arc: arc, moves: Self.twistMoves)
        let outputsBeforeDrag: Int = host.outputs.outputs.count
        for event in events {
            host.view.send(event)
        }
        let dragActions: [PrismSymphonyAction] = Self.actions(of: host, from: outputsBeforeDrag)
        try host.drain()
        #expect(dragActions.count == 1, "touch-turn: the twist gave \(dragActions)")
        if let first = dragActions.first {
            switch first {
            case .turn(let moved, _, _), .set(let moved, _, _):
                #expect(moved == prism, "touch-turn: \(first)")
            default:
                Issue.record("touch-turn: the twist sent \(first)")
            }
        } else {
            Issue.record("touch-turn: the twist sent no action")
        }
        #expect(host.lastCode == "accepted", "touch-turn: \(host.lastCode)")
        #expect(host.core.playState.movesSpent == 1, "touch-turn: moves \(host.core.playState.movesSpent)")
        #expect(host.guide.shownText == PrismTutorial.text(stepID: "check"), "touch-turn: the tutorial advances")
        session.append(try host.checkpoint("touch-turn"))

        // 5. voiceover-set: increment prism 0's element twice and activate it: one accepted set of prism 0 to the
        // index two places on.
        var prismElement: UIAccessibilityElement? = nil
        for element in host.view.objectElements where PrismSymphonySessionHost.controlID(element) == prism {
            prismElement = element
        }
        let element: UIAccessibilityElement = try #require(prismElement)
        let indexBeforeVoiceOver: Int = host.core.playState.settings.indices[prism]
        let outputsBeforeVoiceOver: Int = host.outputs.outputs.count
        var increments: Int = 0
        while increments < Self.voiceOverIncrements {
            element.accessibilityIncrement()
            increments += 1
        }
        _ = element.accessibilityActivate()
        let voiceOverActions: [PrismSymphonyAction] = Self.actions(of: host, from: outputsBeforeVoiceOver)
        try host.drain()
        let allowed: Int = entry.level.prisms[prism].allowed.count
        let wantIndex: Int = (indexBeforeVoiceOver + Self.voiceOverIncrements) % allowed
        #expect(voiceOverActions.count == 1, "voiceover-set: \(voiceOverActions)")
        if let first = voiceOverActions.first, case .set(let moved, let index, _) = first {
            #expect(moved == prism && index == wantIndex, "voiceover-set: \(first)")
        } else {
            Issue.record("voiceover-set: VoiceOver sent no set: \(voiceOverActions)")
        }
        #expect(host.lastCode == "accepted", "voiceover-set: \(host.lastCode)")
        #expect(host.core.playState.settings.indices[prism] == wantIndex,
                "voiceover-set: \(host.core.playState.settings.indices)")
        #expect(host.core.playState.movesSpent == 2, "voiceover-set: moves \(host.core.playState.movesSpent)")
        session.append(try host.checkpoint("voiceover-set"))

        // 6. blocked-commit: Check (Space) commits a setting that does not solve: the play is blocked.
        #expect(host.core.playState.settings != entry.target, "blocked-commit: the script reached the target early")
        host.view.perform(.check)
        try host.drain()
        var blocked: Bool = false
        if case .blocked = host.core.playState.status { blocked = true }
        #expect(host.lastCode == "accepted", "blocked-commit: \(host.lastCode)")
        #expect(blocked, "blocked-commit: the status is \(host.core.playState.status)")
        session.append(try host.checkpoint("blocked-commit"))

        // 7. undo: ⌘Z undoes the commit; the play is playing again with the same settings and moves.
        let settingsBeforeUndo: PrismSettings = host.core.playState.settings
        host.view.perform(.undo)
        try host.drain()
        #expect(host.lastCode == "accepted", "undo: \(host.lastCode)")
        #expect(host.core.playState.status == .playing, "undo: the status is \(host.core.playState.status)")
        #expect(host.core.playState.settings == settingsBeforeUndo && host.core.playState.movesSpent == 2, "undo")
        session.append(try host.checkpoint("undo"))

        // 8. solving-commit: ⌘R (free) back to the start, ps-001's catalog turns one by one with the keys, then
        // Check: ps-001 is solved and its solution (the turns and the commit) is kept.
        host.view.perform(.restart)
        try host.drain()
        #expect(host.lastCode == "accepted", "solving-commit: restart \(host.lastCode)")
        #expect(host.core.playState.movesSpent == 0, "solving-commit: the restart kept moves")
        #expect(host.core.playState.settings == entry.level.startSettings, "solving-commit: not at the start")
        for move in entry.turns {
            try Self.playWitnessMove(move, on: host)
        }
        #expect(host.core.playState.settings == entry.target, "solving-commit: \(host.core.playState.settings)")
        host.view.perform(.check)
        try host.drain()
        #expect(host.lastCode == "accepted", "solving-commit: \(host.lastCode)")
        #expect(host.core.playState.status == .solved, "solving-commit: the status is \(host.core.playState.status)")
        #expect(host.core.progress.solved.contains(Self.levelID), "solving-commit: the solve is recorded")
        let kept: PrismKeptSolution? = host.core.keptSolution(level: Self.levelID)
        #expect(kept != nil, "solving-commit: no kept solution")
        #expect(kept?.moves == entry.turnCount && kept?.actions.count == entry.turns.count + 1,
                "solving-commit: kept \(String(describing: kept))")
        #expect(host.core.outcome?.code == PrismSymphonyExperienceCore.solvedCode, "solving-commit: outcome")
        session.append(try host.checkpoint("solving-commit"))

        // 9. save: the canonical save bytes of the solved session.
        let payload: Data = try host.core.snapshotPayload()
        let savedDigest: String = try host.coreDigest()
        let saved: PrismSymphonySave = host.core.save
        #expect(payload == saved.encoded(), "save: the payload is the canonical save")
        session.append(try host.checkpoint("save"))

        // 10. restore: the save decoded into a new core, shown by a new input view, panel and drawing.
        host.finish("session before restore")
        let restored: PrismSymphonyExperienceCore = try PrismSymphonyExperienceCore.restore(payload: payload,
                                                                                            seed: Self.seed)
        host = try PrismSymphonySessionHost(core: restored, guideStarted: true)
        #expect(try host.coreDigest() == savedDigest, "restore: the digest differs from the saved one")
        #expect(host.core.save == saved, "restore: the restored save differs")
        #expect(host.core.dropped == 0, "restore: \(host.core.dropped) kept solutions dropped")
        #expect(host.core.watchPosition == nil, "restore: watching was restored")
        #expect(host.view.interaction?.selection == nil, "restore: the new view has no selection")
        session.append(try host.checkpoint("restore"))

        // 11. watch-start: the kept solution of ps-001 on a fresh copy, position 0.
        let started: ActionResult = try host.act("watch.start", [1])
        #expect(started.isAccepted, "watch-start: \(started.code)")
        let count: Int = host.core.watchPosition?.count ?? -1
        #expect(count == entry.turns.count + 1, "watch-start: the kept solution holds \(count) actions")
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
            #expect(stepped.code == Self.rule("r03-g03.watch-end"), "watch-end: step \(steps + 1): \(stepped.code)")
            #expect(try host.coreDigest() == before, "watch-end: the refused step changed the digest")
            ended = true
            break
        }
        #expect(ended, "watch-end: watching did not end within \(Self.maxWatchSteps) steps")
        #expect(steps == count, "watch-end: \(steps) steps of \(count)")
        #expect(host.core.watchText == "Step \(count) of \(count)", "watch-end: \(host.core.watchText ?? "nil")")
        let watched: PrismSymphonyState? = host.core.watchState?.play.state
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
            let url: URL = RegressionFixtures.sourceURL(testFile: #filePath,
                                                        name: RegressionFixtures.sessionTranscriptName)
            try RegressionFixtures.write(SessionTranscript(checkpoints: session), to: url)
            print("PROBE session-transcript written=\(url.lastPathComponent) checkpoints=\(session.count)")
            Issue.record("session-transcript.json was written (VC_WRITE_GOLDENS=1); run again without it to compare")
            return
        }
        let pinned: SessionTranscript
        do {
            pinned = try RegressionFixtures.pinnedTranscript(bundle: Bundle.module)
        } catch {
            Issue.record(Comment(rawValue: "\(error)"))
            return
        }
        let differences: [String] = SessionTranscript.differences(session, pinned: pinned, names: Self.names)
        for difference in differences {
            Issue.record(Comment(rawValue: difference))
        }
    }
}
#endif
