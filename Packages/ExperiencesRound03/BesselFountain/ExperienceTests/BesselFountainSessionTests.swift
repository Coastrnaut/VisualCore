// BesselFountainSessionTests — feature R03-G07-09 T-R03G0709-013 (agent E) (FR-R03G0709-007; SC-R03G0709-004; US3;
// spec clarification 3; research D6; data-model.md §Session transcript; analysis A2, A4, A5). One scripted session on
// one simulator host joins the input view (`BesselFountainInputView`, 390 × 844 points, the input tests' viewport),
// the experience core (`BesselFountainExperienceCore`, seed 0, bf-001, driven by the shared `CoreDriver`), the guide
// panel (`BesselFountainGuideView`, the status line) and the lit drawing (`BesselFountainLitDrawing`, tier 0, beat 0,
// the interaction's camera) and runs 12 checkpoints in this order, Gradient Locksmith's session of R03-G06-09 in the
// Fountain's terms:
//   fresh, tutorial, stale, drag, voiceover, check, undo, solve, save, restore, watch-start, watch-end.
// The host plays the presenter's part (no presenter before X-R03-G07): every output of the input view is drained in
// order, its feedback is presented (cues recorded, an announcement taken as the status text) and its actions are
// applied to the core as `ExperienceAction`s (`fountain.step` [slot, dial, direction], `play.undo`, `play.redo`,
// `play.restart`, `play.commit`); a refusal of the rules is turned into feedback with
// `BesselFountainInteraction.rejected(_:action:state:)` (cue, then the announcement when the reason has one), and the
// view is updated with the snapshot of the preview or play setting, the play state and the next tick (the driver's
// tick + 1). Other controls (`level.open`, `watch.*`) go through `CoreDriver.act`. The status line shows, by priority,
// the last spoken text (a refusal or a reading), the watching text ("Step p of n") or
// `FountainGuideFeedback.sentence(for:level:setting:)` of the play status, over the tutorial instruction
// (`FountainTutorial.instruction`) once the panel has been presented (bf-001 has no idea card). Clues follow the
// standard settings resolved against the fixed standard system flags (`GuideSystemFlags.standard`), never the
// simulator's own accessibility settings, so the frame is reproducible. No celebration is set (the drawing's default
// factor 1, analysis A2).
// Script (bf-001: one amplitude slot 0 at mode 1, level 0, level limit 1, pump 1, budget 5, one crown over ring 3;
// its one certified step is slot 0's level by +1):
//   - stale (shared `PuzzleSessionScript.staleAndLocked`): the solving step at tick lastTick − 1 is refused
//     `r03-g07.staleTick` silently by design (cue `none`, no text), then the locked bf-002 is refused `r03-g07.locked`
//     with its text shown and announced; both leave the digest and the save unchanged;
//   - drag: a touch sweep along slot 0's level dial through the view's internal `send(_:)` against the solving
//     direction (the level dial has no ring, so the travel is screen x, to the left for −1; 6 moves of a quarter step
//     travel each, clamped to one step): pending (0, level, −1) and its preview (level −1, allowed by the level limit
//     1 and the pump 1) before release, one `.step(slot: 0, dial: .level, direction: −1)` on release (analysis A5);
//   - voiceover: `accessibilityIncrement()` of slot 0's level element (1001): one `.step(slot: 0, dial: .level,
//     direction: +1)` back to level 0, two moves spent (a further decrement would be the drag's again; an increment
//     past +1 would be refused by the level limit);
//   - check: Check (Space) commits at level 0: the crest misses the crown, moves remain, so the play is blocked by
//     the unmet crown and the status line names it (`FountainGuideFeedback.sentence`);
//   - undo: ⌘Z undoes the commit; the play is playing again with the same setting and moves;
//   - solve: ⌘R restarts, Tab to slot 0 (its level dial), → (the solving step +1), then Check: bf-001 rises and its
//     solution is kept;
//   - save, restore, watch-start, watch-end and the transcript tail: the shared
//     `PuzzleSessionScript.saveRestoreWatch`.
// At each checkpoint the session records, with the shared `SessionCheckpoint` (VisualCoreTestSupport):
//   - core: the state digest hex (`CoreDriver.digest(domain:)` with the experience id "r03-g07.bessel-fountain" as
//     builder domain, as `BesselFountainSaveTests` computes it; the core writes its own domain
//     "r03-g07.bessel-fountain.v2" first);
//   - frame: the SHA-256 hex of the RGBA bytes of a 128 × 128 lit frame of what the player sees (the preview or play
//     setting with the selection highlighted at `highlightGain`, or the watched setting while watching);
//   - accessibility: "status: <the status label's text>" and, per object element of the input view (dials
//     1000 + 2s and 1001 + 2s, crowns 2000 + c, lid slabs 3000 + l, the pump 400), " | <label>: <accessibility
//     value>", so the fountain's readings are pinned too.
// Each checkpoint prints `SessionCheckpoint.probe(code:)` with the host's last result code. The checkpoints are
// compared with `Fixtures/session-transcript.json` (schema 1) by the shared `SessionTranscript.checkOrWrite` with
// Locksmith's parameters (the written path, no failure after writing, a missing fixture recorded and thrown); with
// `VC_WRITE_GOLDENS=1` the transcript is written to the source fixture instead. Every refusal leaves the digest
// unchanged; every refusal with a text is shown and announced. Every host is destroyed with no leaked GPU object and
// no lit part left. No clock, no random source, no wall-clock assertion. Explicit types, plain loops.
#if os(iOS)
import BesselFountainCore
import Foundation
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreSimulation
import VisualCoreTestSupport
import VisualCoreUI
@testable import BesselFountainExperience
@testable import BesselFountainScene

/// The input view, the experience core, the guide panel and the lit drawing of one session (test only). The host
/// does what the presenter will do: drain the view's outputs, apply their actions to the core, report refusals and
/// update the view, the status line and the drawing. It hands itself to the shared session script
/// (`PuzzleSessionHosting`) and takes the shared presenter defaults (`PuzzleSessionTestHosting`).
@MainActor final class BesselFountainSessionHost: PuzzleSessionHosting, PuzzleSessionTestHosting {
    /// The viewport of the input view, points (portrait, `BesselFountainInputTests.viewport`).
    static let viewport: Vec2 = BesselFountainInputTests.viewport
    /// The guide panel's frame, points.
    static let guideFrame: CGRect = CGRect(x: 0, y: 0, width: 390, height: 240)
    /// The frame edge in pixels (clarification 3).
    static let frameSize: Int = 128
    /// The beat of every drawn frame (clarification 3).
    static let beat: Int = 0
    /// The quality tier of every drawn frame (the richest look).
    static let tier: Int = 0

    /// The core and the tick of its last action (the shared driver).
    private(set) var driver: CoreDriver<BesselFountainExperienceCore>
    /// The input view under test.
    let view: BesselFountainInputView
    /// The guide panel (the status line).
    let guide: BesselFountainGuideView
    /// Every output the input view has delivered (the shared `SceneOutputLog`).
    let outputs: FountainOutputLog
    /// What the guide panel announced.
    let guideLog: FountainGuideLog
    /// The lit drawing of the checkpoint frames.
    let drawing: BesselFountainLitDrawing
    /// The render host of the lit drawing.
    let renderHost: RenderHost
    /// The guide settings resolved against the fixed standard system flags.
    let comfort: GuideComfort
    /// The tutorial step shown (0 step, 1 check, 2 lower, 3 free), from the core's progress and the accepted events.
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
    var core: BesselFountainExperienceCore { driver.core }
    /// The text the status line shows now.
    var shownText: String? { guide.shownText }
    /// The last text the guide panel announced.
    var lastAnnouncement: String? { guideLog.announcements.last }
    /// Whether the input view has a selection.
    var hasSelection: Bool { view.interaction?.selection != nil }

    /// A host over `core` at its play: the play's setting frames the interaction and the drawing.
    init(core: BesselFountainExperienceCore, guideStarted: Bool) throws {
        let level: BesselFountainLevel = core.play.level
        let tier0: FountainLook = try FountainLookTable.standard.look(tier: Self.tier)
        let inputView: BesselFountainInputView = BesselFountainInputView()
        let log: FountainOutputLog = inputView.mountForTesting(viewport: Self.viewport)
        let announced: FountainGuideLog = FountainGuideLog()
        let panel: BesselFountainGuideView = BesselFountainGuideView()
        panel.announcer = { (text: String) in announced.announcements.append(text) }
        panel.frame = Self.guideFrame
        panel.layoutIfNeeded()
        let lit: BesselFountainLitDrawing = BesselFountainLitDrawing(level: level, setting: core.playState.setting,
                                                                     look: tier0, reduceFlashing: false)
        lit.setBeat(Self.beat)
        self.driver = CoreDriver<BesselFountainExperienceCore>(core: core, tick: core.playState.lastTick)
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

    /// The engine's action for a play action of the input view: a step is `fountain.step [slot, dial, direction]`
    /// (dial 0 the mode dial, 1 the level dial), the others the shared `play.*` controls.
    static func experienceAction(_ move: BesselFountainAction) -> ExperienceAction {
        switch move {
        case .step(let slot, let dial, let direction, _, let tick):
            let dialValue: Double = dial == .mode ? 0 : 1
            return ExperienceAction(control: "fountain.step", values: [Double(slot), dialValue, Double(direction)],
                                    step: tick)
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
    var recordedOutputs: [FountainInteractionOutput] { outputs.outputs }

    /// The play actions of `output`, in order (`PuzzleSessionTestHosting`).
    func moves(of output: FountainInteractionOutput) -> [BesselFountainAction] {
        output.actions
    }

    /// Presents the feedback of `output` (`PuzzleSessionTestHosting`).
    func presentFeedback(of output: FountainInteractionOutput) {
        present(output.feedback)
    }

    /// Sends `action` to the driven core (`PuzzleSessionTestHosting`).
    func applyToCore(_ action: ExperienceAction) -> ActionResult {
        driver.core.apply(action)
    }

    /// Moves the driver's tick up to the accepted action's (`PuzzleSessionTestHosting`).
    func advanceTick(after move: BesselFountainAction) {
        driver.tick = max(driver.tick, move.tick)
    }

    /// The core refused without a change, so the same play refuses the same action with the typed reason, which
    /// `BesselFountainInteraction.rejected(_:action:state:)` turns into feedback (`PuzzleSessionTestHosting`).
    func reportRefusal(of move: BesselFountainAction) {
        var probe: BesselFountainPlay = core.play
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

    /// The name of `cue` as the session records it: its raw value ("shakeSlot", "lockSlot", "flashPump",
    /// "flashBudget" or "none").
    static func cueName(_ cue: FountainCue) -> String {
        cue.rawValue
    }

    /// Records the cues and takes the announcement of `feedback` as the spoken text.
    func present(_ feedback: [FountainFeedback]) {
        for item in feedback {
            switch item {
            case .cue(let cue):
                cues.append(Self.cueName(cue))
            case .announce(let text):
                refusalText = text
            }
        }
    }

    /// The tutorial events of R03-G07-07 (`FountainTutorial.event(for:)`): an accepted step completes step `step`; a
    /// solve of bf-001 completes step `check`. Other actions complete nothing.
    func advanceTutorial(after move: BesselFountainAction) {
        switch move {
        case .step:
            if tutorialStep == 0 { tutorialStep = 1 }
        case .commit:
            if tutorialStep == 1, core.levelID == "bf-001", core.playState.status == .solved { tutorialStep = 2 }
        case .undo, .redo, .restart:
            break
        }
    }

    /// Hands the view the snapshot of the preview or play setting, the play state and the next tick, and refreshes
    /// the panel.
    func sync() throws {
        let state: BesselFountainState = core.playState
        let level: BesselFountainLevel = core.play.level
        let setting: FountainSetting = view.interaction?.previewSetting(state) ?? state.setting
        let snapshot: FountainSceneSnapshot = try BesselFountainSceneCompiler.compile(level, setting: setting,
                                                                                     tier: Self.tier)
        view.update(level: level, snapshot: snapshot, state: state, tick: driver.tick + 1)
        showGuide()
    }

    /// Shows the spoken, watching or status sentence over the tutorial instruction once the panel is presented.
    func showGuide() {
        guard guideStarted else { return }
        let enabled: Bool = core.settings.tutorial
        let instruction: String? = FountainTutorial.instruction(
            progress: FountainTutorial.restore(step: tutorialStep), levelID: core.levelID, enabled: enabled)
        let card: String? = FountainTutorial.ideaCard(levelID: core.levelID, progress: core.progress,
                                                      enabled: enabled)
        let state: BesselFountainState = core.playState
        let status: String? = FountainGuideFeedback.sentence(for: state.status, level: core.play.level,
                                                             setting: state.setting)
        let feedback: String? = refusalText ?? core.watchText ?? status
        guide.show(instruction: instruction, card: card, feedback: feedback)
    }

    // MARK: Checkpoint values

    /// The state digest of the core as the engine computes it (builder domain the experience id).
    func coreDigest() throws -> String {
        try driver.digest(domain: BesselFountainSessionTests.experienceID)
    }

    /// The SHA-256 hex of the RGBA bytes of the 128 × 128 lit frame of what the player sees now.
    func frameDigest(_ label: String) throws -> String {
        let setting: FountainSetting
        var selection: FountainSelection? = nil
        if let watching = core.watchState {
            setting = watching.play.state.setting
        } else {
            setting = view.interaction?.previewSetting(core.playState) ?? core.playState.setting
            selection = view.interaction?.selection
        }
        drawing.update(setting: setting)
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

    /// The status label's text (its text; `UILabel.accessibilityLabel` is nil outside VoiceOver) and every object
    /// element's label and value (dials, crowns, lid slabs, the pump), in the view's element order.
    func accessibilityValue() -> String {
        let label: UILabel = guide.label
        let status: String = label.isHidden ? "" : (label.text ?? "")
        var text: String = "status: \(status)"
        for element in view.objectElements {
            guard Self.controlID(element) != nil else { continue }
            text += " | \(element.accessibilityLabel ?? ""): \(element.accessibilityValue ?? "")"
        }
        return text
    }

    /// Destroys the render host and checks that no GPU object leaked and no lit part is left.
    func finish(_ label: String) {
        BesselFountainLitStillTests.finish(renderHost, label)
        #expect(drawing.gpuParts == 0, "\(label): \(drawing.gpuParts) lit parts left")
    }
}

@Suite(.serialized) @MainActor struct BesselFountainSessionTests {
    /// The experience id the engine uses as the digest builder's domain (`BesselFountainSaveTests.experienceID`).
    static let experienceID: String = "r03-g07.bessel-fountain"
    /// The seed of the session (the game is seed-independent; the catalog is bundled).
    static let seed: UInt64 = 0
    /// The session's level.
    static let levelID: String = "bf-001"
    /// The locked level opened at the stale checkpoint (catalog number 2).
    static let lockedNumber: Int = 2
    /// The stepped slot (bf-001's one amplitude slot).
    static let slot: Int = 0
    /// The accessibility element of slot 0's level dial (1001 + 2 · slot).
    static let levelElementID: Int = BesselFountainInputTests.elementID(slot: slot, dial: .level)
    /// The 12 checkpoints of clarification 3, in order.
    static let names: [String] = ["fresh", "tutorial", "stale", "drag", "voiceover", "check", "undo", "solve",
                                  "save", "restore", "watch-start", "watch-end"]
    /// The pointer moves of the drag (`BesselFountainInputTests.dragMoves`).
    static let dragMoves: Int = BesselFountainInputTests.dragMoves
    /// The step travel share of one drag move (`BesselFountainInputTests.travelShare`): 1.5 step travels in all,
    /// clamped to one step.
    static let travelShare: Double = BesselFountainInputTests.travelShare
    /// The timestamp of the drag's touch-down, seconds on the event clock.
    static let dragStart: Double = 10
    /// The moves spent before the blocked commit (the drag's step and the VoiceOver step).
    static let movesBeforeCheck: Int = 2
    /// The source fixture written with `VC_WRITE_GOLDENS=1`.
    static let fixtureSource: URL = RegressionFixtures.sourceURL(testFile: #filePath,
                                                                  name: RegressionFixtures.sessionTranscriptName)
    /// The tail of the shared script: Locksmith's transcript parameters (the written path, no failure after writing,
    /// a missing fixture recorded and thrown); level 1 watched, at most 80 steps.
    static let tail: PuzzleSessionTail = PuzzleSessionTail(names: names, fixture: fixtureSource, writtenName: .path,
                                                           failAfterWriting: false,
                                                           loadFailure: .recordMissingAndThrow)

    // MARK: - Helpers

    /// The actions of the outputs of `host` from index `start` on, in order.
    static func actions(of host: BesselFountainSessionHost, from start: Int) -> [BesselFountainAction] {
        var out: [BesselFountainAction] = []
        var index: Int = start
        while index < host.outputs.outputs.count {
            out.append(contentsOf: host.outputs.outputs[index].actions)
            index += 1
        }
        return out
    }

    /// The input-test fixture of what `host` shows now: its level and play state, the snapshot at the play setting
    /// (tier 0) and its pickables, so the input tests' `partPoint` finds view points on it.
    static func shownFixture(_ host: BesselFountainSessionHost,
                             entry: FountainCurriculumEntry) throws -> BesselFountainInputTests.Fixture {
        let state: BesselFountainState = host.core.playState
        let snapshot: FountainSceneSnapshot = try BesselFountainLitStillTests.scene(
            entry, setting: state.setting, tier: BesselFountainSessionHost.tier)
        return BesselFountainInputTests.Fixture(entry: entry, level: entry.level, state: state, snapshot: snapshot,
                                                pickables: BesselFountainPicking.pickables(snapshot))
    }

    /// The setting after one level step of `slot` by `direction` at `setting` (`BesselFountainPlay.stepped`), or nil
    /// when the rules refuse it.
    static func levelStepped(_ level: BesselFountainLevel, setting: FountainSetting, slot: Int,
                             direction: Int) -> FountainSetting? {
        let result: Result<FountainSetting, FountainRejectReason> = BesselFountainPlay.stepped(
            level, setting: setting, slot: slot, dial: .level, direction: direction)
        switch result {
        case .success(let next): return next
        case .failure: return nil
        }
    }

    /// Selects slot `slot` with Tab (at most one press per slot and one more, so a slot Tab never reaches stops the
    /// loop); an amplitude slot's Tab selects its level dial.
    static func selectSlot(_ slot: Int, on host: BesselFountainSessionHost) throws {
        let wanted: FountainSelection = .dial(slot: slot, dial: .level)
        var presses: Int = 0
        let limit: Int = host.core.play.level.slots.count + 1
        while host.view.interaction?.selection != wanted && presses < limit {
            host.view.perform(.nextSlot)
            presses += 1
        }
        try host.drain()
        #expect(host.view.interaction?.selection == wanted, "slot \(slot)'s level dial is not selectable with Tab")
    }

    /// Whether `action` is a step of `slot`'s level dial in `direction`.
    static func isLevelStep(_ action: BesselFountainAction?, slot: Int, direction: Int) -> Bool {
        guard let action, case .step(let stepped, let dial, let sense, _, _) = action else { return false }
        return stepped == slot && dial == .level && sense == direction
    }

    /// The problems right after the stale tick: its cue delivered once (`none`) and the status line still showing
    /// `shown` (staleTick has no spoken text).
    static func staleProblems(_ host: BesselFountainSessionHost, cuesBefore: Int, shown: String) -> [String] {
        var problems: [String] = []
        let cue: String = BesselFountainSessionHost.cueName(.none)
        if !(host.cues.count == cuesBefore + 1 && host.cues.last == cue) {
            problems.append("stale: the refusal's cue was not delivered: \(host.cues)")
        }
        if host.shownText != shown { problems.append("stale: the stale tick shows no text") }
        return problems
    }

    // MARK: - T-R03G0709-013 (FR-007; SC-004)

    @Test func sessionMatchesThePinnedTranscript() async throws {
        let curriculum: FountainCurriculum = try FountainCurriculum.load()
        let entry: FountainCurriculumEntry = try BesselFountainLitStillTests.entry(Self.levelID, in: curriculum)
        let level: BesselFountainLevel = entry.level
        let record: (String) -> Void = { (text: String) -> Void in Issue.record(Comment(rawValue: text)) }
        let solving: FountainMove = try #require(entry.steps.first, "bf-001's witness steps a dial")
        let slot: Int = solving.slot
        var session: [SessionCheckpoint] = []

        // 1. fresh: the prepared core, the composed host; the tutorial is not presented yet.
        let prepared: BesselFountainExperienceCore =
            try await BesselFountainExperienceCore.prepare(seed: Self.seed)
        var host: BesselFountainSessionHost = try BesselFountainSessionHost(core: prepared, guideStarted: false)
        #expect(host.core.levelID == Self.levelID, "the session opens \(host.core.levelID)")
        #expect(host.core.playState.status == .playing && host.core.playState.movesSpent == 0, "fresh play")
        #expect(host.core.playState.setting == level.startSetting, "fresh: the start setting")
        #expect(host.guide.shownText == nil, "fresh: the panel shows nothing yet")
        #expect(entry.steps.count == 1 && slot == Self.slot && solving.dial == .level && solving.direction == 1,
                "fresh: witness \(entry.steps)")
        #expect(level.slots.count == 1 && level.slots[0].kind == .amplitude && level.slots[0].level == 0
                && level.limit == 1 && level.pump == 1, "fresh: bf-001's slot \(level.slots), limit \(level.limit)")
        #expect(level.budget > Self.movesBeforeCheck + 1, "fresh: budget \(level.budget)")
        let elements: [Int: UIAccessibilityElement] = SceneAccessibilityProbe.elements(of: host.view)
        #expect(elements[Self.levelElementID] != nil, "fresh: slot \(slot + 1)'s level element is visible")
        session.append(try host.checkpoint("fresh"))

        // 2. tutorial: the panel shows and announces step 1 of the tutorial ("step").
        host.guideStarted = true
        host.showGuide()
        let stepText: String = FountainTutorial.text(stepID: "step")
        #expect(host.guide.shownText == stepText, "tutorial: \(host.guide.shownText ?? "nil")")
        #expect(host.guideLog.announcements.last == stepText, "tutorial: the instruction is announced")
        session.append(try host.checkpoint("tutorial"))

        // 3. stale (shared): the solving step older than the play's last tick is refused with the digest and the
        // save unchanged, as its cue only; the locked bf-002 is then refused and its text shown and announced.
        let staleMove: BesselFountainAction = .step(slot: slot, dial: .level, direction: solving.direction,
                                                    control: BesselFountainAction.controlID(slot: slot, dial: .level),
                                                    tick: host.core.playState.lastTick - 1)
        let cuesBefore: Int = host.cues.count
        let staleHost: BesselFountainSessionHost = host
        session.append(try PuzzleSessionScript.staleAndLocked(
            host: staleHost, name: "stale", lockedNumber: Self.lockedNumber,
            stale: { () throws -> ActionResult in
                let result: ActionResult = staleHost.apply(staleMove)
                try staleHost.drain()
                return result
            },
            afterStale: { () -> [String] in
                Self.staleProblems(staleHost, cuesBefore: cuesBefore, shown: stepText)
            },
            record: record))

        // 4. drag: a touch sweep along slot 0's level dial against the solving direction through the view's internal
        // handler, as BesselFountainInputTests drives it (no ring on a level dial: screen x, left for −1): pending
        // (0, level, −1) and its preview before release, one step.
        let interaction: BesselFountainInteraction = try #require(host.view.interaction)
        let camera: OrbitCamera = interaction.camera
        let shown: BesselFountainInputTests.Fixture = try Self.shownFixture(host, entry: entry)
        let start: Vec2 = try #require(BesselFountainInputTests.partPoint(shown, id: slot,
                                                                          wanted: .dial(slot: slot, dial: .level),
                                                                          camera: camera),
                                       "drag: a usable view point on slot \(slot + 1)'s level dial")
        let back: Int = -solving.direction
        let expectedPreview: FountainSetting = try #require(
            Self.levelStepped(level, setting: shown.state.setting, slot: slot, direction: back),
            "drag: the rules accept level \(back) on slot \(slot + 1)")
        let arc: Double = interaction.settings.stepTravel * Self.travelShare
        let events: [PointerEvent] = ScenePointerScript.drag(from: start, step: Vec2(Double(back) * arc, 0),
                                                             moves: Self.dragMoves, t0: Self.dragStart,
                                                             release: true)
        let outputsBeforeDrag: Int = host.outputs.outputs.count
        var index: Int = 0
        while index < events.count {
            host.view.send(events[index])
            if index == events.count - 2 {
                let pending: FountainPendingStep? = host.view.interaction?.pending
                #expect(pending?.slot == slot && pending?.dial == .level && pending?.count == back,
                        "drag: pending (\(slot), level, \(back)): \(String(describing: pending))")
                #expect(host.view.interaction?.previewSetting(host.core.playState) == expectedPreview,
                        "drag: the drag previews the step")
            }
            index += 1
        }
        let dragActions: [BesselFountainAction] = Self.actions(of: host, from: outputsBeforeDrag)
        try host.drain()
        #expect(dragActions.count == 1 && Self.isLevelStep(dragActions.first, slot: slot, direction: back),
                "drag: the drag gave \(dragActions)")
        #expect(host.lastCode == "accepted", "drag: \(host.lastCode)")
        #expect(host.view.interaction?.pending == nil, "drag: nothing pending after release")
        #expect(host.core.playState.setting == expectedPreview, "drag: setting \(host.core.playState.setting)")
        #expect(host.core.playState.setting.slots[slot].level == back, "drag: the level is \(back)")
        #expect(host.core.playState.movesSpent == 1, "drag: moves \(host.core.playState.movesSpent)")
        #expect(host.guide.shownText == FountainTutorial.text(stepID: "check"), "drag: the tutorial advances")
        session.append(try host.checkpoint("drag"))

        // 5. voiceover: accessibilityIncrement of slot 0's level element: one accepted step +1 back to level 0.
        let element: UIAccessibilityElement? = SceneAccessibilityProbe.elements(of: host.view)[Self.levelElementID]
        #expect(element != nil, "voiceover: element \(Self.levelElementID)")
        #expect(element?.accessibilityTraits.contains(.adjustable) == true,
                "voiceover: slot \(slot + 1)'s level dial is adjustable")
        let settingBeforeVoiceOver: FountainSetting = host.core.playState.setting
        let expectedVoiceOver: FountainSetting? = Self.levelStepped(level, setting: settingBeforeVoiceOver, slot: slot,
                                                                    direction: solving.direction)
        #expect(expectedVoiceOver == level.startSetting, "voiceover: the increment returns to the start setting")
        let outputsBeforeVoiceOver: Int = host.outputs.outputs.count
        element?.accessibilityIncrement()
        let voiceOverActions: [BesselFountainAction] = Self.actions(of: host, from: outputsBeforeVoiceOver)
        try host.drain()
        #expect(voiceOverActions.count == 1
                && Self.isLevelStep(voiceOverActions.first, slot: slot, direction: solving.direction),
                "voiceover: \(voiceOverActions)")
        #expect(host.lastCode == "accepted", "voiceover: \(host.lastCode)")
        #expect(host.core.playState.setting == expectedVoiceOver, "voiceover: setting \(host.core.playState.setting)")
        #expect(host.core.playState.movesSpent == Self.movesBeforeCheck,
                "voiceover: moves \(host.core.playState.movesSpent)")
        session.append(try host.checkpoint("voiceover"))

        // 6. check: Check (Space) commits at level 0: the crest misses the crown, moves remain, so the play is
        // blocked by the unmet crown and the status line names it.
        #expect(host.core.playState.setting != entry.target, "check: the script reached the target early")
        host.view.perform(.check)
        try host.drain()
        var unmetRing: Int? = nil
        if case .blocked(.crownUnmet(let ring)) = host.core.playState.status { unmetRing = ring }
        #expect(host.lastCode == "accepted", "check: \(host.lastCode)")
        #expect(unmetRing != nil && unmetRing == level.crowns.first?.ring,
                "check: the status is \(host.core.playState.status)")
        let failure: String? = FountainGuideFeedback.sentence(for: host.core.playState.status, level: level,
                                                              setting: host.core.playState.setting)
        #expect(failure != nil && host.guide.shownText == failure,
                "check: the status shows \(host.guide.shownText ?? "nil"), not \(failure ?? "nil")")
        #expect(failure?.contains("ring \(unmetRing ?? -1)") == true, "check: the status names the unmet crown")
        #expect(host.guideLog.announcements.last == failure, "check: the failure is announced")
        session.append(try host.checkpoint("check"))

        // 7. undo: ⌘Z undoes the commit; the play is playing again with the same setting and moves.
        let settingBeforeUndo: FountainSetting = host.core.playState.setting
        host.view.perform(.undo)
        try host.drain()
        #expect(host.lastCode == "accepted", "undo: \(host.lastCode)")
        #expect(host.core.playState.status == .playing, "undo: the status is \(host.core.playState.status)")
        #expect(host.core.playState.setting == settingBeforeUndo
                && host.core.playState.movesSpent == Self.movesBeforeCheck, "undo")
        session.append(try host.checkpoint("undo"))

        // 8. solve: ⌘R restarts, Tab to slot 0's level dial and → (the solving step +1), then Check: bf-001 rises
        // and its solution is kept.
        host.view.perform(.restart)
        try host.drain()
        #expect(host.lastCode == "accepted", "solve: restart \(host.lastCode)")
        #expect(host.core.playState.setting == level.startSetting && host.core.playState.movesSpent == 0,
                "solve: the restart returns to the start")
        try Self.selectSlot(slot, on: host)
        let outputsBeforeSolve: Int = host.outputs.outputs.count
        host.view.perform(.step(dial: .level, direction: solving.direction))
        let solveActions: [BesselFountainAction] = Self.actions(of: host, from: outputsBeforeSolve)
        try host.drain()
        #expect(solveActions.count == 1
                && Self.isLevelStep(solveActions.first, slot: slot, direction: solving.direction),
                "solve: the keys sent \(solveActions)")
        #expect(host.core.playState.setting == entry.target, "solve: \(host.core.playState.setting)")
        host.view.perform(.check)
        try host.drain()
        #expect(host.lastCode == "accepted", "solve: \(host.lastCode)")
        #expect(host.core.playState.status == .solved, "solve: the status is \(host.core.playState.status)")
        #expect(host.core.progress.solved.contains(Self.levelID), "solve: the solve is recorded")
        let kept: FountainKeptSolution? = host.core.keptSolution(level: Self.levelID)
        #expect(kept != nil, "solve: no kept solution")
        #expect(kept?.moves == host.core.playState.movesSpent, "solve: kept \(String(describing: kept))")
        #expect(host.core.outcome?.code == PuzzleCoreParts.solvedCode, "solve: outcome")
        session.append(try host.checkpoint("solve"))

        // 9 … 12 and the transcript (shared): save, restore into a new core and host, watch-start, watch-end; the
        // 12 names checked and the transcript compared (or written with VC_WRITE_GOLDENS=1).
        try PuzzleSessionScript.saveRestoreWatch(
            host: &host, session: &session, seed: Self.seed, watchCount: kept?.actions.count, tail: Self.tail,
            makeHost: { (core: BesselFountainExperienceCore) throws -> BesselFountainSessionHost in
                try BesselFountainSessionHost(core: core, guideStarted: true)
            },
            sameShown: { (watched: BesselFountainState, saved: BesselFountainState) -> Bool in
                watched.setting == saved.setting
            },
            pinned: { () throws -> SessionTranscript in
                try RegressionFixtures.pinnedTranscript(bundle: Bundle.module)
            },
            record: record)
        #expect(host.core.watchPosition == nil && host.core.levelID == Self.levelID, "the restored host ends idle")
    }
}
#endif
