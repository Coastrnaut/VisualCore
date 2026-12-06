// GradientLocksmithSessionTests — feature R03-G06-09 T-R03G0609-016 (agent E) (FR-R03G0609-007; SC-R03G0609-004;
// US3; spec clarification 3; research D6; data-model.md §Session transcript). One scripted session on one simulator
// host joins the input view (`GradientLocksmithInputView`, 390 × 844 points, the input tests' viewport), the
// experience core (`GradientLocksmithExperienceCore`, seed 0, gl-001, driven by the shared `CoreDriver`), the guide
// panel (`GradientLocksmithGuideView`, the status line) and the lit drawing (`GradientLocksmithLitDrawing`, tier 0,
// beat 0, the interaction's camera) and runs 12 checkpoints in this order, Color Alchemy Spires' session of
// R03-G05-09 in Locksmith's terms:
//   fresh, tutorial, stale, drag, voiceover, check, undo, solve, save, restore, watch-start, watch-end.
// The host plays the presenter's part (no presenter before X-R03-G06): every output of the input view is drained in
// order, its feedback is presented (cues recorded, an announcement taken as the status text) and its actions are
// applied to the core as `ExperienceAction`s (`lock.turn` [wheel, direction], `play.undo`, `play.redo`,
// `play.restart`, `play.commit`); a refusal of the rules is turned into feedback with
// `GradientLocksmithInteraction.rejected(_:action:state:)` (cue, then the announcement when the reason has one), and
// the view is updated with the snapshot of the preview or play offsets, the play state and the next tick (the
// driver's tick + 1). Other controls (`level.open`, `watch.*`) go through `CoreDriver.act`. The status line shows, by
// priority, the last spoken text (a refusal or a reading), the watching text ("Step p of n") or
// `LockGuideFeedback.sentence(for:level:offsets:)` of the play status, over the tutorial instruction
// (`LockTutorial.instruction`) once the panel has been presented (gl-001 has no idea card). Clues follow the standard
// settings resolved against the fixed standard system flags (`GuideSystemFlags.standard`), never the simulator's own
// accessibility settings, so the frame is reproducible. No celebration is set (the drawing's default factor 1,
// analysis A2).
// Script (gl-001: wheel 0 fixed, wheel 1 free, 4 sectors, budget 5; its one certified turn is wheel 1 by +1):
//   - stale (shared `PuzzleSessionScript.staleAndLocked`): the solving turn at tick lastTick − 1 is refused
//     `r03-g06.staleTick` silently by design (cue `none`, no text), then the locked gl-002 is refused `r03-g06.locked`
//     with its text shown and announced; both leave the digest and the save unchanged;
//   - drag: a touch twist of wheel 1 through the view's internal `send(_:)` against the solving direction (travel
//     negative, 6 moves of a quarter step travel each, clamped to one sector): pending (1, −1) and its preview before
//     release, one `.turn(wheel: 1, direction: −1)` on release;
//   - voiceover: `accessibilityDecrement()` of wheel 1's adjustable element: one further `.turn(wheel: 1, direction:
//     −1)`, two moves spent;
//   - check: Check (Space) commits a lock that does not open; moves remain, so the play is blocked and the status line
//     names its first failure (`LockGuideFeedback.sentence`);
//   - undo: ⌘Z undoes the commit; the play is playing again with the same offsets and moves;
//   - solve: ⌘R restarts, Tab to wheel 1, → (the solving turn +1), then Check: gl-001 opens and its solution is kept;
//   - save, restore, watch-start, watch-end and the transcript tail: the shared
//     `PuzzleSessionScript.saveRestoreWatch`.
// At each checkpoint the session records, with the shared `SessionCheckpoint` (VisualCoreTestSupport):
//   - core: the state digest hex (`CoreDriver.digest(domain:)` with the experience id "r03-g06.gradient-locksmith"
//     as builder domain, as `GradientLocksmithSaveTests` computes it; the core writes its own domain
//     "r03-g06.gradient-locksmith.v2" first);
//   - frame: the SHA-256 hex of the RGBA bytes of a 128 × 128 lit frame of what the player sees (the preview or play
//     offsets with the selection highlighted at `highlightGain`, or the watched offsets while watching);
//   - accessibility: "status: <the status label's text>" and, per wheel and pin element of the input view (ids below
//     the wheel count, and 1000 + pin), " | <label>: <accessibility value>", so the lock's readings are pinned too.
// Each checkpoint prints `SessionCheckpoint.probe(code:)` with the host's last result code. The checkpoints are
// compared with `Fixtures/session-transcript.json` (schema 1) by the shared `SessionTranscript.checkOrWrite` with
// Spires' parameters (the written path, no failure after writing, a missing fixture recorded and thrown); with
// `VC_WRITE_GOLDENS=1` the transcript is written to the source fixture instead. Every refusal leaves the digest
// unchanged; every refusal with a text is shown and announced. Every host is destroyed with no leaked GPU object and
// no lit part left. No clock, no random source, no wall-clock assertion. Explicit types, plain loops.
#if os(iOS)
import Foundation
import GradientLocksmithCore
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreSimulation
import VisualCoreTestSupport
import VisualCoreUI
@testable import GradientLocksmithExperience
@testable import GradientLocksmithScene

/// The input view, the experience core, the guide panel and the lit drawing of one session (test only). The host
/// does what the presenter will do: drain the view's outputs, apply their actions to the core, report refusals and
/// update the view, the status line and the drawing. It hands itself to the shared session script
/// (`PuzzleSessionHosting`) and takes the shared presenter defaults (`PuzzleSessionTestHosting`).
@MainActor final class GradientLocksmithSessionHost: PuzzleSessionHosting, PuzzleSessionTestHosting {
    /// The viewport of the input view, points (portrait, `GradientLocksmithInputTests.viewport`).
    static let viewport: Vec2 = GradientLocksmithInputTests.viewport
    /// The guide panel's frame, points.
    static let guideFrame: CGRect = CGRect(x: 0, y: 0, width: 390, height: 240)
    /// The frame edge in pixels (clarification 3).
    static let frameSize: Int = 128
    /// The beat of every drawn frame (clarification 3).
    static let beat: Int = 0
    /// The quality tier of every drawn frame (the richest look).
    static let tier: Int = 0
    /// The accessibility id base of the pin elements (`GradientLocksmithPicking.pinElementBase`).
    static let pinElementBase: Int = GradientLocksmithInputTests.pinElementBase

    /// The core and the tick of its last action (the shared driver).
    private(set) var driver: CoreDriver<GradientLocksmithExperienceCore>
    /// The input view under test.
    let view: GradientLocksmithInputView
    /// The guide panel (the status line).
    let guide: GradientLocksmithGuideView
    /// Every output the input view has delivered (the shared `SceneOutputLog`).
    let outputs: LockOutputLog
    /// What the guide panel announced.
    let guideLog: LocksmithGuideLog
    /// The lit drawing of the checkpoint frames.
    let drawing: GradientLocksmithLitDrawing
    /// The render host of the lit drawing.
    let renderHost: RenderHost
    /// The guide settings resolved against the fixed standard system flags.
    let comfort: GuideComfort
    /// The tutorial step shown (0 turn, 1 check, 2 back, 3 free), from the core's progress and the accepted events.
    private(set) var tutorialStep: Int
    /// Whether the tutorial and status panel has been presented.
    var guideStarted: Bool
    /// The last spoken text of the input (a refusal or a reading), shown until the next accepted action.
    var refusalText: String?
    /// The cues of every feedback (`cueName(_:)`), in order.
    private(set) var cues: [String] = []
    /// The result code of the last action applied.
    var lastCode: String = "accepted"
    /// The outputs of `outputs` already drained.
    var drainedOutputs: Int = 0

    /// The driven core.
    var core: GradientLocksmithExperienceCore { driver.core }
    /// The text the status line shows now.
    var shownText: String? { guide.shownText }
    /// The last text the guide panel announced.
    var lastAnnouncement: String? { guideLog.announcements.last }
    /// Whether the input view has a selection.
    var hasSelection: Bool { view.interaction?.selection != nil }

    /// A host over `core` at its play: the play's offsets frame the interaction and the drawing.
    init(core: GradientLocksmithExperienceCore, guideStarted: Bool) throws {
        let level: GradientLocksmithLevel = core.play.level
        let tier0: LockLook = try LockLookTable.standard.look(tier: Self.tier)
        let inputView: GradientLocksmithInputView = GradientLocksmithInputView()
        let log: LockOutputLog = inputView.mountForTesting(viewport: Self.viewport)
        let announced: LocksmithGuideLog = LocksmithGuideLog()
        let panel: GradientLocksmithGuideView = GradientLocksmithGuideView()
        panel.announcer = { (text: String) in announced.announcements.append(text) }
        panel.frame = Self.guideFrame
        panel.layoutIfNeeded()
        let lit: GradientLocksmithLitDrawing = GradientLocksmithLitDrawing(level: level,
                                                                           offsets: core.playState.offsets,
                                                                           look: tier0, reduceFlashing: false)
        lit.setBeat(Self.beat)
        self.driver = CoreDriver<GradientLocksmithExperienceCore>(core: core, tick: core.playState.lastTick)
        self.view = inputView
        self.guide = panel
        self.outputs = log
        self.guideLog = announced
        self.drawing = lit
        self.comfort = GuideComfort(settings: core.settings, shellReduceFlashing: .off, shellReduceMotion: .off,
                                    system: GuideSystemFlags.standard)
        self.renderHost = try RenderHost(scene: lit)
        self.tutorialStep = core.progress.tutorialStep
        self.guideStarted = guideStarted
        try sync()
        lit.camera = inputView.interaction?.camera
    }

    // MARK: Presenter

    /// The engine's action for a play action of the input view: a turn is `lock.turn [wheel, direction]`, the others
    /// the shared `play.*` controls.
    static func experienceAction(_ move: GradientLocksmithAction) -> ExperienceAction {
        switch move {
        case .turn(let wheel, let direction, _, let tick):
            return ExperienceAction(control: "lock.turn", values: [Double(wheel), Double(direction)], step: tick)
        case .undo(_, let tick):
            return ExperienceAction(control: "play.undo", step: tick)
        case .redo(_, let tick):
            return ExperienceAction(control: "play.redo", step: tick)
        case .restart(_, let tick):
            return ExperienceAction(control: "play.restart", step: tick)
        case .commit(_, let tick):
            return ExperienceAction(control: "play.commit", step: tick)
        }
    }

    // The shared presenter defaults (`PuzzleSessionTestHosting`, VisualCoreTestSupport) drain the outputs, apply
    // the play actions, send the other controls and take the checkpoints; the members below are the game's part.

    /// Every output the input view has sent, in order (`PuzzleSessionTestHosting`).
    var recordedOutputs: [LockInteractionOutput] { outputs.outputs }

    /// The play actions of `output`, in order (`PuzzleSessionTestHosting`).
    func moves(of output: LockInteractionOutput) -> [GradientLocksmithAction] {
        output.actions
    }

    /// Presents the feedback of `output` (`PuzzleSessionTestHosting`).
    func presentFeedback(of output: LockInteractionOutput) {
        present(output.feedback)
    }

    /// Sends `action` to the driven core (`PuzzleSessionTestHosting`).
    func applyToCore(_ action: ExperienceAction) -> ActionResult {
        driver.core.apply(action)
    }

    /// Moves the driver's tick up to the accepted action's (`PuzzleSessionTestHosting`).
    func advanceTick(after move: GradientLocksmithAction) {
        driver.tick = max(driver.tick, move.tick)
    }

    /// The core refused without a change, so the same play refuses the same action with the typed reason, which
    /// `GradientLocksmithInteraction.rejected(_:action:state:)` turns into feedback (`PuzzleSessionTestHosting`).
    func reportRefusal(of move: GradientLocksmithAction) {
        var probe: GradientLocksmithPlay = core.play
        if case .failure(let rejection) = probe.apply(move), let interaction = view.interaction {
            present(interaction.rejected(rejection, action: move, state: core.playState))
        }
    }

    /// Sends a control that is not a play action (level, watching, settings) at the driver's next tick
    /// (`CoreDriver.act`; `PuzzleSessionTestHosting`).
    func sendControl(_ control: String, _ values: [Double]) -> ActionResult {
        driver.act(control, values)
    }

    /// Shows a refusal text (for example a locked level's) on the status line, which announces it.
    func showRefusal(_ text: String) {
        refusalText = text
        showGuide()
    }

    /// The name of `cue` as the session records it: "shakeWheel", "lockWheel", "showDriver<w>", "flashBudget" or
    /// "none".
    static func cueName(_ cue: LockCue) -> String {
        switch cue {
        case .shakeWheel: return "shakeWheel"
        case .lockWheel: return "lockWheel"
        case .showDriver(let wheel): return "showDriver\(wheel)"
        case .flashBudget: return "flashBudget"
        case .none: return "none"
        }
    }

    /// Records the cues and takes the announcement of `feedback` as the spoken text.
    func present(_ feedback: [LockFeedback]) {
        for item in feedback {
            switch item {
            case .cue(let cue):
                cues.append(Self.cueName(cue))
            case .announce(let text):
                refusalText = text
            }
        }
    }

    /// The tutorial events of R03-G06-07 (`LockTutorial.event(for:)`): an accepted turn completes step `turn`; a
    /// solve of gl-001 completes step `check`. Other actions complete nothing.
    func advanceTutorial(after move: GradientLocksmithAction) {
        switch move {
        case .turn:
            if tutorialStep == 0 { tutorialStep = 1 }
        case .commit:
            if tutorialStep == 1, core.levelID == "gl-001", core.playState.status == .solved { tutorialStep = 2 }
        case .undo, .redo, .restart:
            break
        }
    }

    /// Hands the view the snapshot of the preview or play offsets, the play state and the next tick, and refreshes
    /// the panel.
    func sync() throws {
        let state: GradientLocksmithState = core.playState
        let level: GradientLocksmithLevel = core.play.level
        let offsets: LockOffsets = view.interaction?.previewOffsets(state) ?? state.offsets
        let snapshot: LockSceneSnapshot = try GradientLocksmithSceneCompiler.compile(level, offsets: offsets,
                                                                                    tier: Self.tier)
        view.update(level: level, snapshot: snapshot, state: state, tick: driver.tick + 1)
        showGuide()
    }

    /// Shows the spoken, watching or status sentence over the tutorial instruction once the panel is presented.
    func showGuide() {
        guard guideStarted else { return }
        let enabled: Bool = core.settings.tutorial
        let instruction: String? = LockTutorial.instruction(
            progress: LockTutorial.restore(step: tutorialStep), levelID: core.levelID, enabled: enabled)
        let card: String? = LockTutorial.ideaCard(levelID: core.levelID, progress: core.progress, enabled: enabled)
        let state: GradientLocksmithState = core.playState
        let status: String? = LockGuideFeedback.sentence(for: state.status, level: core.play.level,
                                                         offsets: state.offsets)
        let feedback: String? = refusalText ?? core.watchText ?? status
        guide.show(instruction: instruction, card: card, feedback: feedback)
    }

    // MARK: Checkpoint values

    /// The state digest of the core as the engine computes it (builder domain the experience id).
    func coreDigest() throws -> String {
        try driver.digest(domain: GradientLocksmithSessionTests.experienceID)
    }

    /// The SHA-256 hex of the RGBA bytes of the 128 × 128 lit frame of what the player sees now.
    func frameDigest(_ label: String) throws -> String {
        let offsets: LockOffsets
        var selection: LockSelection? = nil
        if let watching = core.watchState {
            offsets = watching.play.state.offsets
        } else {
            offsets = view.interaction?.previewOffsets(core.playState) ?? core.playState.offsets
            selection = view.interaction?.selection
        }
        drawing.update(offsets: offsets)
        drawing.camera = view.interaction?.camera
        drawing.setHighlight(selection, gain: view.settings.highlightGain)
        drawing.setClues(comfort.clues)
        drawing.setReduceMotion(false)
        drawing.setBeat(Self.beat)
        let image: StillImage = try renderHost.renderOffscreen(width: Self.frameSize, height: Self.frameSize,
                                                               time: 0)
        #expect(drawing.sceneReason == nil, "\(label): \(drawing.sceneReason ?? "")")
        #expect(drawing.fallbackReason == nil, "\(label): \(drawing.fallbackReason ?? "")")
        #expect(drawing.codeReason == nil, "\(label): \(drawing.codeReason ?? "")")
        #expect(renderHost.lastError == nil, "\(label): \(String(describing: renderHost.lastError))")
        #expect(image.width == Self.frameSize && image.height == Self.frameSize, "\(label): frame size")
        return StableHash.sha256Hex(image.rgba)
    }

    /// The control id of an object element (its identifier "scene-object-<id>"), or nil.
    static func controlID(_ element: UIAccessibilityElement) -> Int? {
        controlID(identifier: element.accessibilityIdentifier, prefix: objectElementPrefix)
    }

    /// Whether `id` is a wheel element (0 … wheels − 1) or a pin element (1000 + pin) of `level`.
    static func isLockElement(_ id: Int, level: GradientLocksmithLevel) -> Bool {
        if id >= 0 && id < level.wheels.count { return true }
        return id >= pinElementBase && id - pinElementBase < level.pins.count
    }

    /// The status label's text (its text; `UILabel.accessibilityLabel` is nil outside VoiceOver) and every wheel and
    /// pin element's label and value, in the view's element order.
    func accessibilityValue() -> String {
        let label: UILabel = guide.label
        let status: String = label.isHidden ? "" : (label.text ?? "")
        var text: String = "status: \(status)"
        let level: GradientLocksmithLevel = core.play.level
        for element in view.objectElements {
            guard let id = Self.controlID(element), Self.isLockElement(id, level: level) else { continue }
            text += " | \(element.accessibilityLabel ?? ""): \(element.accessibilityValue ?? "")"
        }
        return text
    }

    /// Destroys the render host and checks that no GPU object leaked and no lit part is left.
    func finish(_ label: String) {
        GradientLocksmithLitStillTests.finish(renderHost, label)
        #expect(drawing.gpuParts == 0, "\(label): \(drawing.gpuParts) lit parts left")
    }
}

@Suite(.serialized) @MainActor struct GradientLocksmithSessionTests {
    /// The experience id the engine uses as the digest builder's domain (`GradientLocksmithSaveTests.experienceID`).
    static let experienceID: String = "r03-g06.gradient-locksmith"
    /// The seed of the session (the game is seed-independent; the catalog is bundled).
    static let seed: UInt64 = 0
    /// The session's level.
    static let levelID: String = "gl-001"
    /// The locked level opened at the stale checkpoint (catalog number 2).
    static let lockedNumber: Int = 2
    /// The 12 checkpoints of clarification 3, in order.
    static let names: [String] = ["fresh", "tutorial", "stale", "drag", "voiceover", "check", "undo", "solve",
                                  "save", "restore", "watch-start", "watch-end"]
    /// The pointer moves of the drag (`GradientLocksmithInputTests.dragMoves`).
    static let dragMoves: Int = GradientLocksmithInputTests.dragMoves
    /// The step travel share of one drag move (`GradientLocksmithInputTests.travelShare`): 1.5 step travels in all,
    /// clamped to one sector.
    static let travelShare: Double = GradientLocksmithInputTests.travelShare
    /// The timestamp of the drag's touch-down, seconds on the event clock.
    static let dragStart: Double = 10
    /// The moves spent before the failing commit (the drag's turn and the VoiceOver turn).
    static let movesBeforeCheck: Int = 2
    /// The source fixture written with `VC_WRITE_GOLDENS=1`.
    static let fixtureSource: URL = RegressionFixtures.sourceURL(testFile: #filePath,
                                                                  name: RegressionFixtures.sessionTranscriptName)
    /// The tail of the shared script: Spires' transcript parameters (the written path, no failure after writing, a
    /// missing fixture recorded and thrown); level 1 watched, at most 80 steps.
    static let tail: PuzzleSessionTail = PuzzleSessionTail(names: names, fixture: fixtureSource, writtenName: .path,
                                                           failAfterWriting: false,
                                                           loadFailure: .recordMissingAndThrow)

    // MARK: - Helpers

    /// The actions of the outputs of `host` from index `start` on, in order.
    static func actions(of host: GradientLocksmithSessionHost, from start: Int) -> [GradientLocksmithAction] {
        var out: [GradientLocksmithAction] = []
        var index: Int = start
        while index < host.outputs.outputs.count {
            out.append(contentsOf: host.outputs.outputs[index].actions)
            index += 1
        }
        return out
    }

    /// The input-test fixture of what `host` shows now: its level and play state, the snapshot at the play offsets
    /// (tier 0) and its pickables, so the input tests' `partPoint` and `twist` find view points on it.
    static func shownFixture(_ host: GradientLocksmithSessionHost,
                             entry: LockCurriculumEntry) throws -> GradientLocksmithInputTests.Fixture {
        let state: GradientLocksmithState = host.core.playState
        let snapshot: LockSceneSnapshot = try GradientLocksmithLitStillTests.scene(
            entry, offsets: state.offsets, tier: GradientLocksmithSessionHost.tier)
        return GradientLocksmithInputTests.Fixture(entry: entry, level: entry.level, state: state, snapshot: snapshot,
                                                   pickables: GradientLocksmithPicking.pickables(snapshot))
    }


    /// Selects wheel `wheel` with Tab (at most one press per wheel and one more, so a wheel Tab never reaches stops
    /// the loop).
    static func selectWheel(_ wheel: Int, on host: GradientLocksmithSessionHost) throws {
        var presses: Int = 0
        let limit: Int = host.core.play.level.wheels.count + 1
        while host.view.interaction?.selection != .wheel(wheel) && presses < limit {
            host.view.perform(.nextFree)
            presses += 1
        }
        try host.drain()
        #expect(host.view.interaction?.selection == .wheel(wheel), "wheel \(wheel) is not selectable with Tab")
    }

    /// Whether `action` is a turn of `wheel` in `direction`.
    static func isTurn(_ action: GradientLocksmithAction?, wheel: Int, direction: Int) -> Bool {
        guard let action, case .turn(let turned, let sense, _, _) = action else { return false }
        return turned == wheel && sense == direction
    }

    /// The problems right after the stale tick: its cue delivered once (`none`) and the status line still showing
    /// `shown` (staleTick has no spoken text).
    static func staleProblems(_ host: GradientLocksmithSessionHost, cuesBefore: Int, shown: String) -> [String] {
        var problems: [String] = []
        let cue: String = GradientLocksmithSessionHost.cueName(.none)
        if !(host.cues.count == cuesBefore + 1 && host.cues.last == cue) {
            problems.append("stale: the refusal's cue was not delivered: \(host.cues)")
        }
        if host.shownText != shown { problems.append("stale: the stale tick shows no text") }
        return problems
    }

    // MARK: - T-R03G0609-016 (FR-007; SC-004)

    @Test func sessionMatchesThePinnedTranscript() async throws {
        let curriculum: LockCurriculum = try LockCurriculum.load()
        let entry: LockCurriculumEntry = try GradientLocksmithLitStillTests.entry(Self.levelID, in: curriculum)
        let level: GradientLocksmithLevel = entry.level
        let record: (String) -> Void = { (text: String) -> Void in Issue.record(Comment(rawValue: text)) }
        let solving: LockMove = try #require(entry.turns.first, "gl-001's witness turns a wheel")
        let wheel: Int = solving.wheel
        var session: [SessionCheckpoint] = []

        // 1. fresh: the prepared core, the composed host; the tutorial is not presented yet.
        let prepared: GradientLocksmithExperienceCore =
            try await GradientLocksmithExperienceCore.prepare(seed: Self.seed)
        var host: GradientLocksmithSessionHost = try GradientLocksmithSessionHost(core: prepared,
                                                                                  guideStarted: false)
        #expect(host.core.levelID == Self.levelID, "the session opens \(host.core.levelID)")
        #expect(host.core.playState.status == .playing && host.core.playState.movesSpent == 0, "fresh play")
        #expect(host.core.playState.offsets == level.startOffsets, "fresh: the start offsets")
        #expect(host.guide.shownText == nil, "fresh: the panel shows nothing yet")
        #expect(entry.turns.count == 1 && solving.direction == 1 && level.budget > Self.movesBeforeCheck + 1,
                "fresh: witness \(entry.turns), budget \(level.budget)")
        #expect(level.freeWheels.contains(wheel), "fresh: wheel \(wheel) is free")
        // Every wheel has a visible element at the authored view (the input tests' rule; a pin may be hidden).
        var wheelElements: Int = 0
        for element in host.view.objectElements {
            if let id = GradientLocksmithSessionHost.controlID(element), id >= 0, id < level.wheels.count {
                wheelElements += 1
            }
        }
        #expect(wheelElements == level.wheels.count, "fresh: wheel elements \(wheelElements)")
        session.append(try host.checkpoint("fresh"))

        // 2. tutorial: the panel shows and announces step 1 of the tutorial ("turn").
        host.guideStarted = true
        host.showGuide()
        let turnText: String = LockTutorial.text(stepID: "turn")
        #expect(host.guide.shownText == turnText, "tutorial: \(host.guide.shownText ?? "nil")")
        #expect(host.guideLog.announcements.last == turnText, "tutorial: the instruction is announced")
        session.append(try host.checkpoint("tutorial"))

        // 3. stale (shared): the solving turn older than the play's last tick is refused with the digest and the
        // save unchanged, as its cue only; the locked gl-002 is then refused and its text shown and announced.
        let staleMove: GradientLocksmithAction = .turn(wheel: wheel, direction: solving.direction,
                                                       control: GradientLocksmithAction.controlID(wheel: wheel),
                                                       tick: host.core.playState.lastTick - 1)
        let cuesBefore: Int = host.cues.count
        let staleHost: GradientLocksmithSessionHost = host
        session.append(try PuzzleSessionScript.staleAndLocked(
            host: staleHost, name: "stale", lockedNumber: Self.lockedNumber,
            stale: { () throws -> ActionResult in
                let result: ActionResult = staleHost.apply(staleMove)
                try staleHost.drain()
                return result
            },
            afterStale: { () -> [String] in
                Self.staleProblems(staleHost, cuesBefore: cuesBefore, shown: turnText)
            },
            record: record))

        // 4. drag: a touch twist of wheel 1 against the solving direction through the view's internal handler, as
        // GradientLocksmithInputTests drives it: pending (1, −1) and its preview before release, one turn.
        let interaction: GradientLocksmithInteraction = try #require(host.view.interaction)
        let camera: OrbitCamera = interaction.camera
        let shown: GradientLocksmithInputTests.Fixture = try Self.shownFixture(host, entry: entry)
        let ring: RingTwist = try #require(GradientLocksmithInputTests.twist(shown, wheel: wheel, camera: camera),
                                           "drag: wheel \(wheel) has a twist ring")
        let start: Vec2 = try #require(GradientLocksmithInputTests.partPoint(shown, id: wheel, wanted: .wheel(wheel),
                                                                            camera: camera, twist: ring),
                                       "drag: a usable view point on wheel \(wheel)")
        let arc: Double = interaction.settings.stepTravel * Self.travelShare
        let back: Int = -solving.direction
        let expectedPreview: LockOffsets = GradientLocksmithLock.turned(level, offsets: shown.state.offsets,
                                                                        wheel: wheel, by: back)
        let events: [PointerEvent] = ScenePointerScript.twist(from: start, twist: ring, arc: arc,
                                                              moves: Self.dragMoves, t0: Self.dragStart,
                                                              release: true, direction: back).events
        let outputsBeforeDrag: Int = host.outputs.outputs.count
        var index: Int = 0
        while index < events.count {
            host.view.send(events[index])
            if index == events.count - 2 {
                let pending: LockPendingTurn? = host.view.interaction?.pending
                #expect(pending?.wheel == wheel && pending?.count == back,
                        "drag: pending (\(wheel), \(back)): \(String(describing: pending))")
                #expect(host.view.interaction?.previewOffsets(host.core.playState) == expectedPreview,
                        "drag: the drag previews the turn")
            }
            index += 1
        }
        let dragActions: [GradientLocksmithAction] = Self.actions(of: host, from: outputsBeforeDrag)
        try host.drain()
        #expect(dragActions.count == 1 && Self.isTurn(dragActions.first, wheel: wheel, direction: back),
                "drag: the drag gave \(dragActions)")
        #expect(host.lastCode == "accepted", "drag: \(host.lastCode)")
        #expect(host.view.interaction?.pending == nil, "drag: nothing pending after release")
        #expect(host.core.playState.offsets == expectedPreview, "drag: offsets \(host.core.playState.offsets)")
        #expect(host.core.playState.movesSpent == 1, "drag: moves \(host.core.playState.movesSpent)")
        #expect(host.guide.shownText == LockTutorial.text(stepID: "check"), "drag: the tutorial advances")
        session.append(try host.checkpoint("drag"))

        // 5. voiceover: accessibilityDecrement of wheel 1's adjustable element: one further accepted turn −1.
        let element: UIAccessibilityElement? = SceneAccessibilityProbe.elements(of: host.view)[wheel]
        #expect(element != nil, "voiceover: element \(wheel)")
        #expect(element?.accessibilityTraits.contains(.adjustable) == true, "voiceover: wheel \(wheel) is adjustable")
        let offsetsBeforeVoiceOver: LockOffsets = host.core.playState.offsets
        let expectedVoiceOver: LockOffsets = GradientLocksmithLock.turned(level, offsets: offsetsBeforeVoiceOver,
                                                                          wheel: wheel, by: back)
        let outputsBeforeVoiceOver: Int = host.outputs.outputs.count
        element?.accessibilityDecrement()
        let voiceOverActions: [GradientLocksmithAction] = Self.actions(of: host, from: outputsBeforeVoiceOver)
        try host.drain()
        #expect(voiceOverActions.count == 1 && Self.isTurn(voiceOverActions.first, wheel: wheel, direction: back),
                "voiceover: \(voiceOverActions)")
        #expect(host.lastCode == "accepted", "voiceover: \(host.lastCode)")
        #expect(host.core.playState.offsets == expectedVoiceOver, "voiceover: offsets \(host.core.playState.offsets)")
        #expect(host.core.playState.movesSpent == Self.movesBeforeCheck,
                "voiceover: moves \(host.core.playState.movesSpent)")
        session.append(try host.checkpoint("voiceover"))

        // 6. check: Check (Space) commits a lock that does not open; moves remain, so the play is blocked and the
        // status line names its first failure.
        #expect(host.core.playState.offsets != entry.target, "check: the script reached the target early")
        host.view.perform(.check)
        try host.drain()
        var blocked: Bool = false
        if case .blocked = host.core.playState.status { blocked = true }
        #expect(host.lastCode == "accepted", "check: \(host.lastCode)")
        #expect(blocked, "check: the status is \(host.core.playState.status)")
        let failure: String? = LockGuideFeedback.sentence(for: host.core.playState.status, level: level,
                                                          offsets: host.core.playState.offsets)
        #expect(failure != nil && host.guide.shownText == failure,
                "check: the status shows \(host.guide.shownText ?? "nil"), not \(failure ?? "nil")")
        #expect(host.guideLog.announcements.last == failure, "check: the failure is announced")
        session.append(try host.checkpoint("check"))

        // 7. undo: ⌘Z undoes the commit; the play is playing again with the same offsets and moves.
        let offsetsBeforeUndo: LockOffsets = host.core.playState.offsets
        host.view.perform(.undo)
        try host.drain()
        #expect(host.lastCode == "accepted", "undo: \(host.lastCode)")
        #expect(host.core.playState.status == .playing, "undo: the status is \(host.core.playState.status)")
        #expect(host.core.playState.offsets == offsetsBeforeUndo
                && host.core.playState.movesSpent == Self.movesBeforeCheck, "undo")
        session.append(try host.checkpoint("undo"))

        // 8. solve: ⌘R restarts, Tab to wheel 1 and → (the solving turn +1), then Check: gl-001 opens and its
        // solution is kept.
        host.view.perform(.restart)
        try host.drain()
        #expect(host.lastCode == "accepted", "solve: restart \(host.lastCode)")
        #expect(host.core.playState.offsets == level.startOffsets && host.core.playState.movesSpent == 0,
                "solve: the restart returns to the start")
        try Self.selectWheel(wheel, on: host)
        let outputsBeforeSolve: Int = host.outputs.outputs.count
        host.view.perform(.turn(solving.direction))
        let solveActions: [GradientLocksmithAction] = Self.actions(of: host, from: outputsBeforeSolve)
        try host.drain()
        #expect(solveActions.count == 1
                && Self.isTurn(solveActions.first, wheel: wheel, direction: solving.direction),
                "solve: the keys sent \(solveActions)")
        #expect(host.core.playState.offsets == entry.target, "solve: \(host.core.playState.offsets)")
        host.view.perform(.check)
        try host.drain()
        #expect(host.lastCode == "accepted", "solve: \(host.lastCode)")
        #expect(host.core.playState.status == .solved, "solve: the status is \(host.core.playState.status)")
        #expect(host.core.progress.solved.contains(Self.levelID), "solve: the solve is recorded")
        let kept: LockKeptSolution? = host.core.keptSolution(level: Self.levelID)
        #expect(kept != nil, "solve: no kept solution")
        #expect(kept?.moves == host.core.playState.movesSpent, "solve: kept \(String(describing: kept))")
        #expect(host.core.outcome?.code == PuzzleCoreParts.solvedCode, "solve: outcome")
        session.append(try host.checkpoint("solve"))

        // 9 … 12 and the transcript (shared): save, restore into a new core and host, watch-start, watch-end; the
        // 12 names checked and the transcript compared (or written with VC_WRITE_GOLDENS=1).
        try PuzzleSessionScript.saveRestoreWatch(
            host: &host, session: &session, seed: Self.seed, watchCount: kept?.actions.count, tail: Self.tail,
            makeHost: { (core: GradientLocksmithExperienceCore) throws -> GradientLocksmithSessionHost in
                try GradientLocksmithSessionHost(core: core, guideStarted: true)
            },
            sameShown: { (watched: GradientLocksmithState, saved: GradientLocksmithState) -> Bool in
                watched.offsets == saved.offsets
            },
            pinned: { () throws -> SessionTranscript in
                try RegressionFixtures.pinnedTranscript(bundle: Bundle.module)
            },
            record: record)
        #expect(host.core.watchPosition == nil && host.core.levelID == Self.levelID, "the restored host ends idle")
    }
}
#endif
