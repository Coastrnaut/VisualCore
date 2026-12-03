// HarmonicHelixSessionTests — feature R03-G01-09 T-R03G0109-012 (agent D) (FR-R03G0109-007, 012; SC-R03G0109-004;
// US3; clarification 3; data-model.md §Session transcript). One scripted session on one simulator host joins the
// input view (`HarmonicHelixInputView`), the experience core (`HarmonicHelixExperienceCore`, seed 0, hh-001), the
// guide panel (`HarmonicHelixGuideView`, the status line) and the lit drawing (`HarmonicHelixLitDrawing`, tier 0,
// spin tick 0, the interaction's camera) and runs 12 checkpoints in this order:
//   fresh, tutorial-1, stale-tick, touch-turn, voiceover-set, blocked-commit, undo, solving-commit, save, restore,
//   watch-start, watch-end.
// The host plays the presenter's part: every output of the input view is drained in order, its actions are applied
// to the core as `ExperienceAction`s, a refusal of the rules is turned into feedback with
// `HarmonicHelixInteraction.rejected(_:action:state:)` (cue, then the announcement when the reason has one), and the
// view is updated with the preview snapshot, the play state and the next tick. The status line shows, by priority,
// the last refusal text, the watching text (`watchText`, "Step p of n") or `HelixFeedback.sentence(for:)` of the
// play status, over the tutorial instruction (`HelixTutorial.instruction`) once the tutorial has been presented.
// At each checkpoint the session records:
//   - core: the state digest hex (`writeDigest` into a `DigestBuilder` with the engine's domain, the experience id);
//   - frame: the SHA-256 hex of the RGBA bytes of a 128 × 128 lit frame of what the player sees (the preview steps
//     with the selected spiral highlighted, or the watched copy while watching);
//   - accessibility: "status: <the status label's spoken text>" and, per dial element of the input view,
//     " | <label>: <accessibility value>".
// The checkpoints are compared, one by one and naming the checkpoint, with `Fixtures/session-transcript.json`
// (schema 1, `checkpoints`: [{accessibility, core, frame, name}]); with `VC_WRITE_GOLDENS=1` the transcript is written
// to the source fixture (sorted keys, schema 1) instead of compared. Refused actions (a stale tick, a locked level)
// leave the digest unchanged. Every host is destroyed with no leaked GPU object. No clock, no random source, no
// wall-clock assertion. Explicit types, plain loops.
#if os(iOS)
import Foundation
import HarmonicHelixCore
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
@testable import HarmonicHelixExperience
@testable import HarmonicHelixScene

/// One checkpoint of the session transcript (data-model.md §Session transcript).
struct HelixSessionCheckpoint: Codable, Equatable, Sendable {
    /// The status label and the dial elements as VoiceOver reads them.
    var accessibility: String
    /// The core's state digest, 64 hex digits.
    var core: String
    /// The SHA-256 of the 128 × 128 lit frame's RGBA bytes, 64 hex digits.
    var frame: String
    /// The checkpoint name (clarification 3).
    var name: String
}

/// The session transcript fixture: schema 1 and the 12 checkpoints in order.
struct HelixSessionTranscript: Codable, Equatable, Sendable {
    var checkpoints: [HelixSessionCheckpoint]
    var schema: Int
}

/// The input view, the experience core, the guide panel and the lit drawing of one session (test only). The host
/// does what the presenter will do: drain the view's outputs, apply their actions to the core, report refusals and
/// update the view, the status line and the drawing.
@MainActor final class HarmonicHelixSessionHost {
    /// The phone viewport of the input view, points (the viewport of HarmonicHelixInputTests).
    static let viewFrame: CGRect = CGRect(x: 0, y: 0, width: 390, height: 844)
    /// The guide panel's frame, points.
    static let guideFrame: CGRect = CGRect(x: 0, y: 0, width: 390, height: 240)
    /// The frame edge in pixels (clarification 3).
    static let frameSize: Int = 128

    private(set) var core: HarmonicHelixExperienceCore
    let view: HarmonicHelixInputView
    let guide: HarmonicHelixGuideView
    let outputs: HelixOutputLog
    let guideLog: HelixGuideLog
    let drawing: HarmonicHelixLitDrawing
    let renderHost: RenderHost
    /// The tick of the next play action (the play's last tick + 1).
    private(set) var tick: Int
    /// The tutorial step shown (0 turn, 1 check, 2 order, 3 free), from the core's progress and the accepted events.
    private(set) var tutorialStep: Int
    /// Whether the tutorial and status panel has been presented.
    var guideStarted: Bool
    /// The text of the last refusal, shown until the next accepted action.
    private(set) var refusalText: String?
    /// The cues of every refusal, "<cue>@<dial or -1>", in order.
    private(set) var cues: [String] = []
    /// The result code of the last action applied.
    private(set) var lastCode: String = "accepted"
    /// The outputs of `outputs` already drained.
    private var drained: Int = 0

    /// A host over `core` at its play: the start snapshot frames the interaction and the drawing.
    init(core: HarmonicHelixExperienceCore, guideStarted: Bool) throws {
        let level: HarmonicHelixLevel = core.play.level
        let snapshot: HelixSceneSnapshot = try HarmonicHelixSceneCompiler.compile(level, steps: core.playState.steps,
                                                                                spinTick: 0, tier: 0)
        let interaction: HarmonicHelixInteraction = HarmonicHelixInteraction(level: level, snapshot: snapshot)
        let log: HelixOutputLog = HelixOutputLog()
        let handler: @MainActor (HelixInteractionOutput) -> Void = { (output: HelixInteractionOutput) in
            log.record(output)
        }
        let inputView: HarmonicHelixInputView = HarmonicHelixInputView(interaction: interaction, handler: handler)
        inputView.frame = Self.viewFrame
        inputView.layoutIfNeeded()
        let announced: HelixGuideLog = HelixGuideLog()
        let panel: HarmonicHelixGuideView = HarmonicHelixGuideView()
        panel.announcer = { (text: String) in announced.announcements.append(text) }
        panel.frame = Self.guideFrame
        panel.layoutIfNeeded()
        let look: HelixLook = try HelixLookTable.standard.look(tier: 0)
        let lit: HarmonicHelixLitDrawing = HarmonicHelixLitDrawing(snapshot: snapshot, look: look,
                                                                   camera: interaction.camera)
        self.core = core
        self.view = inputView
        self.guide = panel
        self.outputs = log
        self.guideLog = announced
        self.drawing = lit
        self.renderHost = try RenderHost(scene: lit)
        self.tick = core.playState.lastTick + 1
        self.tutorialStep = core.progress.tutorialStep
        self.guideStarted = guideStarted
        try sync()
    }

    // MARK: Presenter

    /// The engine's action for a play action of the input view.
    static func experienceAction(_ move: HarmonicHelixAction) -> ExperienceAction {
        switch move {
        case .turn(let dial, let by, let tick):
            return ExperienceAction(control: "dial.turn", values: [Double(dial), Double(by)], step: tick)
        case .set(let dial, let step, let tick):
            return ExperienceAction(control: "dial.set", values: [Double(dial), Double(step)], step: tick)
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
            let output: HelixInteractionOutput = outputs.outputs[drained]
            drained += 1
            present(output)
            for move in output.actions { _ = apply(move) }
        }
        try sync()
    }

    /// Applies one play action to the core. An accepted action clears the refusal text and advances the tutorial;
    /// a refusal of the play's rules is reported through `HarmonicHelixInteraction.rejected(_:action:state:)`.
    @discardableResult
    func apply(_ move: HarmonicHelixAction) -> ActionResult {
        let result: ActionResult = core.apply(Self.experienceAction(move))
        lastCode = result.code
        if result.isAccepted {
            refusalText = nil
            advanceTutorial(after: move)
            tick = core.playState.lastTick + 1
            return result
        }
        // The core refused without a change, so the same play refuses the same action with the typed reason.
        var probe: HarmonicHelixPlay = core.play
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
    func present(_ output: HelixInteractionOutput) {
        for item in output.feedback {
            switch item {
            case .cue(let cue, dial: let dial):
                cues.append("\(cue.rawValue)@\(dial ?? -1)")
            case .announce(let text):
                refusalText = text
            }
        }
    }

    /// The tutorial events of research D4: an accepted turn or set completes step `turn`; a solve of hh-001 completes
    /// step `check`. Other actions complete nothing.
    func advanceTutorial(after move: HarmonicHelixAction) {
        switch move {
        case .turn, .set:
            if tutorialStep == 0 { tutorialStep = 1 }
        case .commit:
            if tutorialStep == 1, core.levelID == "hh-001", core.playState.status == .solved { tutorialStep = 2 }
        case .undo, .redo, .restart:
            break
        }
    }

    /// Hands the view the preview snapshot, the play state and the next tick, and refreshes the panel.
    func sync() throws {
        let steps: [Int] = view.interaction.previewSteps(core.playState)
        let snapshot: HelixSceneSnapshot = try HarmonicHelixSceneCompiler.compile(core.play.level, steps: steps,
                                                                                spinTick: 0, tier: 0)
        view.update(snapshot: snapshot, state: core.playState, tick: tick)
        showGuide()
    }

    /// Shows the refusal, watching or status sentence over the tutorial instruction once the panel is presented.
    func showGuide() {
        guard guideStarted else { return }
        let enabled: Bool = core.settings.tutorial
        let instruction: String? = HelixTutorial.instruction(progress: HelixTutorial.restore(step: tutorialStep),
                                                             levelID: core.levelID, enabled: enabled)
        let card: String? = HelixTutorial.ideaCard(levelID: core.levelID, progress: core.progress, enabled: enabled)
        let status: String = HarmonicHelixCore.HelixFeedback.sentence(for: core.playState.status)
        let feedback: String = refusalText ?? core.watchText ?? status
        guide.show(instruction: instruction, card: card, feedback: feedback)
    }

    // MARK: Checkpoint values

    /// The state digest of the core as the engine computes it (domain the experience id).
    func coreDigest() throws -> String {
        var builder: DigestBuilder = DigestBuilder(domain: HarmonicHelixSessionTests.experienceID)
        try core.writeDigest(into: &builder)
        return builder.finish().hex
    }

    /// The SHA-256 hex of the RGBA bytes of the 128 × 128 lit frame of what the player sees now.
    func frameDigest(_ label: String) throws -> String {
        let level: HarmonicHelixLevel
        let steps: [Int]
        var spiral: Int? = nil
        if let watching = core.watchState {
            level = watching.play.level
            steps = watching.play.state.steps
        } else {
            level = core.play.level
            steps = view.interaction.previewSteps(core.playState)
            if let selection = view.interaction.selection, selection >= 0, selection < level.dials.count {
                spiral = level.dials[selection].spiral
            }
        }
        let snapshot: HelixSceneSnapshot = try HarmonicHelixSceneCompiler.compile(level, steps: steps, spinTick: 0,
                                                                                tier: 0)
        drawing.update(snapshot: snapshot)
        drawing.camera = view.interaction.camera
        drawing.setHighlight(spiral: spiral, factor: HelixInputSettings.standard.highlightRim)
        let image: StillImage = try renderHost.renderOffscreen(width: Self.frameSize, height: Self.frameSize,
                                                               time: 0)
        #expect(drawing.fallbackReason == nil, "\(label): \(drawing.fallbackReason ?? "")")
        #expect(renderHost.lastError == nil, "\(label): \(String(describing: renderHost.lastError))")
        #expect(image.width == Self.frameSize && image.height == Self.frameSize, "\(label): frame size")
        return StableHash.sha256Hex(image.rgba)
    }

    /// The status label's spoken text (its text; `UILabel.accessibilityLabel` is nil outside VoiceOver) and every
    /// dial element's label and value.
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
    func checkpoint(_ name: String) throws -> HelixSessionCheckpoint {
        let checkpoint: HelixSessionCheckpoint = HelixSessionCheckpoint(
            accessibility: accessibilityValue(), core: try coreDigest(), frame: try frameDigest(name), name: name)
        print("PROBE session \(name) core=\(checkpoint.core.prefix(12)) frame=\(checkpoint.frame.prefix(12)) "
              + "code=\(lastCode) a11y=\"\(checkpoint.accessibility)\"")
        return checkpoint
    }

    /// Destroys the render host and checks that no GPU object leaked and no lit part is left.
    func finish(_ label: String) {
        HarmonicHelixLitStillTests.finish(renderHost, label)
        #expect(drawing.gpuParts == 0, "\(label): \(drawing.gpuParts) lit parts left")
    }
}

@Suite(.serialized) @MainActor struct HarmonicHelixSessionTests {
    /// The experience id the engine uses as the digest domain.
    static let experienceID: String = "r03-g01.harmonic-helix"
    /// The seed of the session (the game is seed-independent; the catalog is bundled).
    static let seed: UInt64 = 0
    /// The session's level.
    static let levelID: String = "hh-001"
    /// The transcript schema.
    static let schema: Int = 1
    /// The 12 checkpoints of clarification 3, in order.
    static let names: [String] = ["fresh", "tutorial-1", "stale-tick", "touch-turn", "voiceover-set",
                                  "blocked-commit", "undo", "solving-commit", "save", "restore", "watch-start",
                                  "watch-end"]
    /// The most `watch.step` actions tried (a kept solution holds at most 64 actions).
    static let maxWatchSteps: Int = 80
    /// The source fixture written with `VC_WRITE_GOLDENS=1`.
    static let fixtureSource: URL = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        .appendingPathComponent("Fixtures").appendingPathComponent("session-transcript.json")

    // MARK: - Helpers

    /// The code of a rule refusal as `ActionResult.code` gives it.
    static func rule(_ code: String) -> String {
        "action.rule." + code
    }

    /// The pinned transcript from the test bundle.
    static func pinnedTranscript() throws -> HelixSessionTranscript {
        guard let url = Bundle.module.url(forResource: "session-transcript", withExtension: "json",
                                          subdirectory: "Fixtures") else {
            Issue.record("Fixtures/session-transcript.json is not in the test bundle")
            throw CocoaError(.fileNoSuchFile)
        }
        let data: Data = try Data(contentsOf: url)
        return try JSONDecoder().decode(HelixSessionTranscript.self, from: data)
    }

    /// Writes `checkpoints` to the source fixture: sorted keys, schema 1, a final newline.
    static func write(_ checkpoints: [HelixSessionCheckpoint]) throws {
        let encoder: JSONEncoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        var data: Data = try encoder.encode(HelixSessionTranscript(checkpoints: checkpoints, schema: schema))
        data.append(contentsOf: Array("\n".utf8))
        try data.write(to: fixtureSource, options: .atomic)
        print("PROBE session-transcript written=\(fixtureSource.path) checkpoints=\(checkpoints.count)")
    }

    /// Compares the session with the pinned transcript, checkpoint by checkpoint, naming the checkpoint.
    static func compare(_ session: [HelixSessionCheckpoint], with pinned: HelixSessionTranscript) {
        #expect(pinned.schema == schema, "the pinned transcript has schema \(pinned.schema), not \(schema)")
        let countNote: String = "the pinned transcript holds \(pinned.checkpoints.count) checkpoints, not "
            + "\(names.count) (generate it with VC_WRITE_GOLDENS=1)"
        #expect(pinned.checkpoints.count == names.count, Comment(rawValue: countNote))
        for index in 0..<session.count {
            let got: HelixSessionCheckpoint = session[index]
            guard index < pinned.checkpoints.count else {
                Issue.record("\(got.name): missing from the pinned transcript")
                continue
            }
            let want: HelixSessionCheckpoint = pinned.checkpoints[index]
            #expect(want.name == got.name, "checkpoint \(index + 1): pinned \(want.name), session \(got.name)")
            #expect(got.core == want.core, "\(got.name): core digest \(got.core), pinned \(want.core)")
            #expect(got.frame == want.frame, "\(got.name): frame digest \(got.frame), pinned \(want.frame)")
            #expect(got.accessibility == want.accessibility,
                    "\(got.name): accessibility \"\(got.accessibility)\", pinned \"\(want.accessibility)\"")
        }
    }

    // MARK: - T-R03G0109-012 (FR-007; SC-004)

    @Test func sessionMatchesThePinnedTranscript() async throws {
        let curriculum: HelixCurriculum = try HelixCurriculum.load()
        let entry: HelixCurriculumEntry = try HarmonicHelixLitStillTests.entry(Self.levelID, in: curriculum)
        var session: [HelixSessionCheckpoint] = []

        // 1. fresh: the prepared core, the composed host; the tutorial is not presented yet.
        let prepared: HarmonicHelixExperienceCore = try await HarmonicHelixExperienceCore.prepare(seed: Self.seed)
        var host: HarmonicHelixSessionHost = try HarmonicHelixSessionHost(core: prepared, guideStarted: false)
        #expect(host.core.levelID == Self.levelID, "the session opens \(host.core.levelID)")
        #expect(host.core.playState.status == .playing && host.core.playState.movesSpent == 0, "fresh play")
        #expect(host.guide.shownText == nil, "fresh: the panel shows nothing yet")
        #expect(host.view.objectElements.count == entry.level.dials.count, "fresh: one element per dial")
        session.append(try host.checkpoint("fresh"))

        // 2. tutorial-1: the panel shows and announces step 1 of the tutorial ("turn").
        host.guideStarted = true
        host.showGuide()
        let turnText: String = HelixTutorial.text(stepID: "turn")
        #expect(host.guide.shownText == turnText, "tutorial-1: \(host.guide.shownText ?? "nil")")
        #expect(host.guideLog.announcements.last == turnText, "tutorial-1: the instruction is announced")
        session.append(try host.checkpoint("tutorial-1"))

        // 3. stale-tick: a turn older than the play's last tick is refused with the digest unchanged; the refusal
        // reaches the player as its cue (staleTick has no spoken text, research D9 of R03-G01-06). A locked level is
        // then refused, digest unchanged, and its text is shown and announced.
        let digestBeforeStale: String = try host.coreDigest()
        let saveBeforeStale: HelixSave = host.core.save
        let cuesBefore: Int = host.cues.count
        let staleMove: HarmonicHelixAction = .turn(dial: 0, by: 1, tick: host.core.playState.lastTick - 1)
        let stale: ActionResult = host.apply(staleMove)
        try host.drain()
        #expect(stale.code == Self.rule("r03-g01.staleTick"), "stale-tick: \(stale.code)")
        #expect(try host.coreDigest() == digestBeforeStale, "stale-tick: the digest changed")
        #expect(host.core.save == saveBeforeStale, "stale-tick: the save changed")
        #expect(host.cues.count == cuesBefore + 1 && host.cues.last == "\(RejectCue.none.rawValue)@0",
                "stale-tick: the refusal's cue was not delivered: \(host.cues)")
        let locked: ActionResult = try host.act("level.open", [2])
        #expect(locked.code == Self.rule("r03-g01.locked"), "stale-tick: level.open 2 gave \(locked.code)")
        #expect(try host.coreDigest() == digestBeforeStale, "stale-tick: the locked refusal changed the digest")
        if case .failure(let refusal) = host.core.progress.open(HarmonicHelixPersistenceStillTests.id(2)) {
            host.showRefusal(refusal.text)
            #expect(host.guideLog.announcements.last == refusal.text, "stale-tick: the refusal is announced")
            #expect(host.guide.shownText == refusal.text, "stale-tick: the refusal is shown")
        } else {
            Issue.record("stale-tick: hh-002 opens on a fresh progress")
        }
        session.append(try host.checkpoint("stale-tick"))

        // 4. touch-turn: a synthetic drag from spiral 0 over two step travels gives one accepted turn.
        let shown: HelixSceneSnapshot = try HarmonicHelixSceneCompiler.compile(
            entry.level, steps: host.view.interaction.previewSteps(host.core.playState), spinTick: 0, tier: 0)
        let fixture: HarmonicHelixInputTests.Fixture = HarmonicHelixInputTests.Fixture(
            level: entry.level, state: host.core.playState, snapshot: shown,
            pickables: HarmonicHelixPicking.pickables(level: entry.level, snapshot: shown))
        let camera: OrbitCamera = host.view.interaction.camera
        let touch: (touch: Vec2, direction: Vec2) = try #require(HarmonicHelixInputTests.spiralTouch(fixture,
                                                                                                    camera: camera))
        let travel: Double = HelixInputSettings.standard.stepTravel * 2 / 4
        let step: Vec2 = Vec2(touch.direction.x * travel, touch.direction.y * travel)
        let outputsBeforeDrag: Int = host.outputs.outputs.count
        for event in HarmonicHelixInputTests.drag(from: touch.touch, step: step, moves: 4) {
            host.view.send(event)
        }
        var dragActions: Int = 0
        for index in outputsBeforeDrag..<host.outputs.outputs.count {
            dragActions += host.outputs.outputs[index].actions.count
        }
        try host.drain()
        #expect(dragActions == 1, "touch-turn: the drag gave \(dragActions) actions")
        #expect(host.lastCode == "accepted", "touch-turn: \(host.lastCode)")
        #expect(host.core.playState.movesSpent == 1, "touch-turn: moves \(host.core.playState.movesSpent)")
        #expect(host.guide.shownText == HelixTutorial.text(stepID: "check"), "touch-turn: the tutorial advances")
        session.append(try host.checkpoint("touch-turn"))

        // 5. voiceover-set: increment dial 0's element once and activate it: one accepted turn by +1.
        var dialElement: UIAccessibilityElement? = nil
        for element in host.view.objectElements where element.accessibilityIdentifier == "scene-object-0" {
            dialElement = element
        }
        let element: UIAccessibilityElement = try #require(dialElement)
        let stepsBeforeVoiceOver: [Int] = host.core.playState.steps
        element.accessibilityIncrement()
        _ = element.accessibilityActivate()
        try host.drain()
        let wantVoiceOver: Int = (stepsBeforeVoiceOver[0] + 1) % entry.level.dials[0].steps
        #expect(host.lastCode == "accepted", "voiceover-set: \(host.lastCode)")
        #expect(host.core.playState.steps[0] == wantVoiceOver, "voiceover-set: \(host.core.playState.steps)")
        #expect(host.core.playState.movesSpent == 2, "voiceover-set: moves \(host.core.playState.movesSpent)")
        session.append(try host.checkpoint("voiceover-set"))

        // 6. blocked-commit: Check (Space) commits a setting that does not solve: the play is blocked.
        #expect(host.core.playState.steps != entry.target, "blocked-commit: the script reached the witness early")
        host.view.perform(.check)
        try host.drain()
        var blocked: Bool = false
        if case .blocked = host.core.playState.status { blocked = true }
        #expect(host.lastCode == "accepted", "blocked-commit: \(host.lastCode)")
        #expect(blocked, "blocked-commit: the status is \(host.core.playState.status)")
        session.append(try host.checkpoint("blocked-commit"))

        // 7. undo: ⌘Z undoes the commit; the play is playing again with the same dials and moves.
        let stepsBeforeUndo: [Int] = host.core.playState.steps
        host.view.perform(.undo)
        try host.drain()
        #expect(host.lastCode == "accepted", "undo: \(host.lastCode)")
        #expect(host.core.playState.status == .playing, "undo: the status is \(host.core.playState.status)")
        #expect(host.core.playState.steps == stepsBeforeUndo && host.core.playState.movesSpent == 2, "undo")
        session.append(try host.checkpoint("undo"))

        // 8. solving-commit: → or ← to the witness step of dial 0, Return, then Check: hh-001 is solved and kept.
        if host.view.interaction.selection != 0 { host.view.perform(.nextDial) }
        let delta: Int = entry.target[0] - host.core.playState.steps[0]
        var pressed: Int = 0
        while pressed < abs(delta) {
            host.view.perform(delta > 0 ? .pendingUp : .pendingDown)
            pressed += 1
        }
        if delta != 0 { host.view.perform(.apply) }
        try host.drain()
        #expect(host.core.playState.steps == entry.target, "solving-commit: \(host.core.playState.steps)")
        host.view.perform(.check)
        try host.drain()
        #expect(host.lastCode == "accepted", "solving-commit: \(host.lastCode)")
        #expect(host.core.playState.status == .solved, "solving-commit: the status is \(host.core.playState.status)")
        #expect(host.core.progress.solved.contains(Self.levelID), "solving-commit: the solve is recorded")
        #expect(host.core.keptSolution(level: Self.levelID) != nil, "solving-commit: no kept solution")
        #expect(host.core.outcome?.code == HarmonicHelixExperienceCore.solvedCode, "solving-commit: outcome")
        session.append(try host.checkpoint("solving-commit"))

        // 9. save: the canonical save bytes of the solved session.
        let payload: Data = try host.core.snapshotPayload()
        let savedDigest: String = try host.coreDigest()
        let saved: HelixSave = host.core.save
        #expect(payload == saved.encoded(), "save: the payload is the canonical save")
        session.append(try host.checkpoint("save"))

        // 10. restore: the save decoded into a new core, shown by a new input view, panel and drawing.
        host.finish("session before restore")
        let restored: HarmonicHelixExperienceCore = try HarmonicHelixExperienceCore.restore(payload: payload,
                                                                                            seed: Self.seed)
        host = try HarmonicHelixSessionHost(core: restored, guideStarted: true)
        #expect(try host.coreDigest() == savedDigest, "restore: the digest differs from the saved one")
        #expect(host.core.save == saved, "restore: the restored save differs")
        #expect(host.core.dropped == 0, "restore: \(host.core.dropped) kept solutions dropped")
        #expect(host.core.watchPosition == nil, "restore: watching was restored")
        #expect(host.view.interaction.selection == nil, "restore: the new view has no selection")
        session.append(try host.checkpoint("restore"))

        // 11. watch-start: the kept solution of hh-001 on a fresh copy, position 0.
        let started: ActionResult = try host.act("watch.start", [1])
        #expect(started.isAccepted, "watch-start: \(started.code)")
        let count: Int = host.core.watchPosition?.count ?? -1
        #expect(count > 0, "watch-start: the kept solution is empty")
        #expect(host.core.watchText == "Step 0 of \(count)", "watch-start: \(host.core.watchText ?? "nil")")
        #expect(host.guide.shownText == host.core.watchText, "watch-start: the status shows the watching text")
        session.append(try host.checkpoint("watch-start"))

        // 12. watch-end: step to the end (the next step is refused watch-end), then stop.
        var steps: Int = 0
        var ended: Bool = false
        while steps < Self.maxWatchSteps {
            let stepped: ActionResult = try host.act("watch.step")
            if stepped.isAccepted {
                steps += 1
                continue
            }
            #expect(stepped.code == Self.rule("r03-g01.watch-end"), "watch-end: step \(steps + 1): \(stepped.code)")
            ended = true
            break
        }
        #expect(ended, "watch-end: watching did not end within \(Self.maxWatchSteps) steps")
        #expect(steps == count, "watch-end: \(steps) steps of \(count)")
        #expect(host.core.watchText == "Step \(count) of \(count)", "watch-end: \(host.core.watchText ?? "nil")")
        let watched: HarmonicHelixState? = host.core.watchState?.play.state
        #expect(watched?.status == .solved, "watch-end: the watched copy is not solved")
        #expect(watched?.steps == saved.play.steps, "watch-end: the watched steps differ from the solved play")
        let digestWhileWatching: String = try host.coreDigest()
        let stopped: ActionResult = try host.act("watch.stop")
        #expect(stopped.isAccepted, "watch-end: watch.stop gave \(stopped.code)")
        #expect(host.core.watchPosition == nil, "watch-end: still watching after watch.stop")
        #expect(try host.coreDigest() == digestWhileWatching && digestWhileWatching == savedDigest,
                "watch-end: watching changed the digest")
        #expect(host.core.save == saved, "watch-end: watching changed the save")
        session.append(try host.checkpoint("watch-end"))
        host.finish("session after restore")

        // The transcript: 12 named checkpoints in order, compared (or written with VC_WRITE_GOLDENS=1).
        var names: [String] = []
        for checkpoint in session { names.append(checkpoint.name) }
        #expect(names == Self.names, "the session ran \(names)")
        if ProcessInfo.processInfo.environment["VC_WRITE_GOLDENS"] == "1" {
            try Self.write(session)
            return
        }
        Self.compare(session, with: try Self.pinnedTranscript())
    }
}
#endif
