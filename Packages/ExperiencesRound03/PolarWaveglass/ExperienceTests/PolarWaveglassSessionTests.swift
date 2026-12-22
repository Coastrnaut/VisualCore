// PolarWaveglassSessionTests — feature R03-G09-09 T-R03G0909-028 (agent F) (FR-R03G0909-007; SC-R03G0909-004; US3;
// spec clarification 3; research D6; data-model.md §Session transcript). One scripted session on one simulator host
// joins the input view (`PolarWaveglassInputView`, 390 × 844 points, the input tests' viewport), the experience core
// (`PolarWaveglassExperienceCore`, seed 0, pw-001, driven by the shared `CoreDriver`), the guide panel
// (`PolarWaveglassGuideView`, the status line) and the lit drawing (`PolarWaveglassLitDrawing`, tier 0, beat 0, the
// level's palette and variety, the interaction's camera) and runs 12 checkpoints in this order, Phase Prism's session
// of R03-G08-09 in the Waveglass's terms:
//   fresh, tutorial, stale, drag, voiceover, check, undo, solve, save, restore, watch-start, watch-end.
// The host plays the presenter's part (no presenter before X-R03-G09): every output of the input view is drained in
// order, its feedback is presented (cues recorded, an announcement taken as the status text) and its actions are
// applied to the core as `ExperienceAction`s (`polar.petals`, `polar.amplitude`, `polar.twist` [lens, direction],
// `play.undo`, `play.redo`, `play.restart`, `play.commit`); a refusal of the rules is turned into feedback with
// `PolarWaveglassInteraction.rejected(_:action:play:)` (cue, then the announcement when the reason has one), and the
// view is updated with the snapshot of the preview or play setting, the play and the next tick (the driver's tick +
// 1). Other controls (`level.open`, `watch.*`) go through `CoreDriver.act`. The status line shows, by priority, the
// last spoken text (a refusal or a reading), the watching text ("Step p of n") or `PolarGuideFeedback.sentence(for:)`
// of the play, over the tutorial instruction (`PolarTutorial.instruction`) once the panel has been presented (pw-001
// has no idea card). Clues follow the standard settings resolved against the fixed standard system flags
// (`GuideSystemFlags.standard`), never the simulator's own accessibility settings, so the frame is reproducible. No
// celebration is set (the drawing's default factor 1). The moves of the recorded outputs from an index on are the
// shared lift R1 `moves(fromOutput:)` (research D11), not a game copy.
// Script (pw-001: one lens, twist 2 adjustable on the ring of 24 spokes, petals and amplitude fixed, one gate at spoke
// 0, budget 6, no shards; its witness is lens 0's twist −1 twice, to twist 0):
//   - stale (shared `PuzzleSessionScript.staleAndLocked`): a solving step at tick −1 (below the fresh play's tick,
//     which is nil before its first action) is refused `r03-g09.staleTick` silently by design (cue `none`, no text),
//     then the locked pw-002 (`lockedNumber` 2) is refused `r03-g09.locked` with its text shown and announced; both
//     leave the digest and the save unchanged;
//   - drag: a touch sweep of lens 0's twist through the view's `send(_:)` against the solving direction (around the
//     lens's hub ring when it is usable at the touch-down point, else along screen x, to the right for +1; 6 moves of a
//     quarter step travel each, the sweep of `PolarWaveglassInputTests`): pending (lens 0 twist, +1) and its preview
//     (twist 3) before release, one `.step(control: "lens0.twist", direction: +1)` on release: 2 → 3;
//   - voiceover: `accessibilityDecrement()` of element 100 (lens 0's twist): one `.step(…, direction: −1)`: 3 → 2, two
//     moves spent (the ring of 24 wraps, so no limit refuses it);
//   - check: Check (Space) commits at twist 2: the crest misses the gate, the outcome is `failedCommit` and the status
//     line names the first failure (`PolarGuideFeedback.sentence(for:)`);
//   - undo: ⌘Z restores the snapshot before the last accepted step (a commit enters no history), so the VoiceOver step
//     is undone (research D6: expected twist 3 with one move spent; confirmed by the first run and recorded by the
//     lead in T-R03G0909-029; the transcript fixture is the oracle of the whole checkpoint, so only the open play is
//     asserted here);
//   - solve: ⌘R restarts, Tab to lens 0's twist, ← twice (the witness), then Check: pw-001 blooms and its solution is
//     kept;
//   - save, restore, watch-start, watch-end and the transcript tail: the shared
//     `PuzzleSessionScript.saveRestoreWatch`.
// At each checkpoint the session records, with the shared `SessionCheckpoint` (VisualCoreTestSupport):
//   - core: the state digest hex (`CoreDriver.digest(domain:)` with the experience id "r03-g09.polar-waveglass" as
//     builder domain, as `PolarWaveglassSaveTests` computes it; the core writes its own domain
//     "r03-g09.polar-waveglass.v2" first);
//   - frame: the SHA-256 hex of the RGBA bytes of a 128 × 128 lit frame of what the player sees (the preview or play
//     setting with the selection highlighted at `highlightGain`, or the watched setting while watching);
//   - accessibility: the shared `SceneAccessibilitySummary.text(status: guide.label, elements: view.objectElements)`
//     ("status: <the status label's text>" and " | <label>: <value>" per object element: the three dials 100 … 102,
//     the crests 20 + c and the gate 200), so the Waveglass's readings are pinned too.
// Each checkpoint prints `SessionCheckpoint.probe(code:)` with the host's last result code. The checkpoints are
// compared with `Fixtures/session-transcript.json` (schema 1) by the shared `SessionTranscript.checkOrWrite` with Phase
// Prism's parameters (the written path, no failure after writing, a missing fixture recorded and thrown); with
// `VC_WRITE_GOLDENS=1` the transcript is written to the source fixture instead. Every refusal leaves the digest
// unchanged; every refusal with a text is shown and announced. Every host is destroyed with no leaked GPU object and
// no lit part left. No clock, no random source, no wall-clock assertion. Explicit types, plain loops.
#if os(iOS)
import Foundation
import PolarWaveglassCore
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreSimulation
import VisualCoreTestSupport
import VisualCoreUI
@testable import PolarWaveglassExperience
@testable import PolarWaveglassScene

/// The input view, the experience core, the guide panel and the lit drawing of one session (test only). The host
/// does what the presenter will do: drain the view's outputs, apply their actions to the core, report refusals and
/// update the view, the status line and the drawing. It hands itself to the shared session script
/// (`PuzzleSessionHosting`) and takes the shared presenter defaults (`PuzzleSessionTestHosting`).
@MainActor final class PolarWaveglassSessionHost: PuzzleSessionHosting, PuzzleSessionTestHosting {
    /// The viewport of the input view, points (portrait, `PolarWaveglassInputTests.viewport`).
    static let viewport: Vec2 = PolarWaveglassInputTests.viewport
    /// The guide panel's frame, points.
    static let guideFrame: CGRect = CGRect(x: 0, y: 0, width: 390, height: 240)
    /// The frame edge in pixels (clarification 3).
    static let frameSize: Int = 128
    /// The beat of every drawn frame (clarification 3).
    static let beat: Int = 0
    /// The quality tier of every drawn frame (the richest look).
    static let tier: Int = 0

    /// The core and the tick of its last action (the shared driver).
    private(set) var driver: CoreDriver<PolarWaveglassExperienceCore>
    /// The input view under test.
    let view: PolarWaveglassInputView
    /// The guide panel (the status line).
    let guide: PolarWaveglassGuideView
    /// Every output the input view has delivered (the shared `SceneOutputLog`).
    let outputs: PolarOutputLog
    /// What the guide panel announced.
    let guideLog: PolarGuideLog
    /// The lit drawing of the checkpoint frames.
    let drawing: PolarWaveglassLitDrawing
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
    var core: PolarWaveglassExperienceCore { driver.core }
    /// The text the status line shows now.
    var shownText: String? { guide.shownText }
    /// The last text the guide panel announced.
    var lastAnnouncement: String? { guideLog.announcements.last }
    /// Whether the input view has a selection.
    var hasSelection: Bool { view.interaction?.selection != nil }

    /// A host over `core` at its play, drawn over the backdrop of `palette` with `variety` (the level's curriculum
    /// values): the play's setting frames the interaction and the drawing.
    init(core: PolarWaveglassExperienceCore, palette: WaveglassPalette, variety: WaveglassVariety,
         guideStarted: Bool) throws {
        let level: PolarWaveglassLevel = core.play.level
        let tier0: WaveglassLook = try WaveglassLookTable.standard.look(tier: Self.tier)
        let inputView: PolarWaveglassInputView = PolarWaveglassInputView()
        let log: PolarOutputLog = inputView.mountForTesting(viewport: Self.viewport)
        let announced: PolarGuideLog = PolarGuideLog()
        let panel: PolarWaveglassGuideView = PolarWaveglassGuideView()
        panel.announcer = { (text: String) in announced.announcements.append(text) }
        panel.frame = Self.guideFrame
        panel.layoutIfNeeded()
        let lit: PolarWaveglassLitDrawing = try PolarWaveglassLitDrawing(level: level, setting: core.play.setting,
                                                                         look: tier0, palette: palette,
                                                                         variety: variety, reduceFlashing: false)
        lit.setBeat(Self.beat)
        self.driver = CoreDriver<PolarWaveglassExperienceCore>(core: core, tick: core.play.tick ?? 0)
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

    /// The engine's action for a play action of the input view: a dial step "lens<i>.<dial>" is `polar.<dial>
    /// [i, direction]`, the others the shared `play.*` controls. A step whose control names no dial (never sent by
    /// the view) goes out as `polar.twist [-1, direction]`, which the engine refuses before the core.
    static func experienceAction(_ move: PolarWaveglassAction) -> ExperienceAction {
        switch move {
        case .step(let control, let direction, let tick):
            guard let variable = PolarVariable(controlID: control) else {
                return ExperienceAction(control: "polar.twist", values: [-1, Double(direction)], step: tick)
            }
            return ExperienceAction(control: "polar." + variable.dial.rawValue,
                                    values: [Double(variable.lens), Double(direction)], step: tick)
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

    // The shared presenter defaults (`PuzzleSessionTestHosting`, VisualCoreTestSupport) drain the outputs, apply
    // the play actions, send the other controls, take the checkpoints and give the moves of the outputs from an index
    // on (R1 `moves(fromOutput:)`); the members below are the game's part.

    /// Every output the input view has sent, in order (`PuzzleSessionTestHosting`).
    var recordedOutputs: [PolarInteractionOutput] { outputs.outputs }

    /// The play actions of `output`, in order (`PuzzleSessionTestHosting`).
    func moves(of output: PolarInteractionOutput) -> [PolarWaveglassAction] {
        output.actions
    }

    /// Presents the feedback of `output` (`PuzzleSessionTestHosting`).
    func presentFeedback(of output: PolarInteractionOutput) {
        present(output.feedback)
    }

    /// Sends `action` to the driven core (`PuzzleSessionTestHosting`).
    func applyToCore(_ action: ExperienceAction) -> ActionResult {
        driver.core.apply(action)
    }

    /// Moves the driver's tick up to the accepted action's (`PuzzleSessionTestHosting`).
    func advanceTick(after move: PolarWaveglassAction) {
        driver.tick = max(driver.tick, move.tick)
    }

    /// The core refused without a change, so the same play refuses the same action with the typed reason, which
    /// `PolarWaveglassInteraction.rejected(_:action:play:)` turns into feedback (`PuzzleSessionTestHosting`).
    func reportRefusal(of move: PolarWaveglassAction) {
        var probe: PolarWaveglassPlay = core.play
        if case .failure(let rejection) = probe.apply(move), let interaction = view.interaction {
            present(interaction.rejected(rejection, action: move, play: core.play))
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

    /// The name of `cue` as the session records it: its raw value ("shakeDial", "lockDial", "flashBudget" or
    /// "none").
    static func cueName(_ cue: ActionRejected.Cue) -> String {
        cue.rawValue
    }

    /// Records the cues and takes the announcement of `feedback` as the spoken text.
    func present(_ feedback: [PolarFeedback]) {
        for item in feedback {
            switch item {
            case .cue(let cue):
                cues.append(Self.cueName(cue))
            case .announce(let text):
                refusalText = text
            }
        }
    }

    /// The tutorial events of R03-G09-07 (`PolarTutorial.event(for:)`): an accepted dial step completes step `turn`;
    /// a solve of pw-001 completes step `check`. Other actions complete nothing.
    func advanceTutorial(after move: PolarWaveglassAction) {
        switch move {
        case .step:
            if tutorialStep == 0 { tutorialStep = 1 }
        case .commit:
            if tutorialStep == 1, core.levelID == "pw-001", core.play.outcome == .solved { tutorialStep = 2 }
        case .undo, .redo, .restart:
            break
        }
    }

    /// Hands the view the snapshot of the preview or play setting, the play and the next tick, and refreshes the
    /// panel.
    func sync() throws {
        let play: PolarWaveglassPlay = core.play
        let level: PolarWaveglassLevel = play.level
        let setting: PolarSetting = view.interaction?.previewSetting(play) ?? play.setting
        let snapshot: PolarSceneSnapshot = try PolarWaveglassSceneCompiler.compile(level, setting: setting,
                                                                                   tier: Self.tier)
        view.update(level: level, snapshot: snapshot, play: play, tick: driver.tick + 1)
        showGuide()
    }

    /// Shows the spoken, watching or status sentence over the tutorial instruction once the panel is presented.
    func showGuide() {
        guard guideStarted else { return }
        let enabled: Bool = core.settings.tutorial
        let instruction: String? = PolarTutorial.instruction(
            progress: PolarTutorial.restore(step: tutorialStep), levelID: core.levelID, enabled: enabled)
        let card: String? = PolarTutorial.ideaCard(levelID: core.levelID, progress: core.progress, enabled: enabled)
        let status: String? = PolarGuideFeedback.sentence(for: core.play)
        let feedback: String? = refusalText ?? core.watchText ?? status
        guide.show(instruction: instruction, card: card, feedback: feedback)
    }

    // MARK: Checkpoint values

    /// The state digest of the core as the engine computes it (builder domain the experience id).
    func coreDigest() throws -> String {
        try driver.digest(domain: PolarWaveglassSessionTests.experienceID)
    }

    /// The SHA-256 hex of the RGBA bytes of the 128 × 128 lit frame of what the player sees now.
    func frameDigest(_ label: String) throws -> String {
        let setting: PolarSetting
        var selection: PolarSelection? = nil
        if let watching = core.watchState {
            setting = watching.play.setting
        } else {
            setting = view.interaction?.previewSetting(core.play) ?? core.play.setting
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

    /// The status label's text (its text; `UILabel.accessibilityLabel` is nil outside VoiceOver) and every object
    /// element's label and value (dials, crests, gates, shards), in the view's element order (the shared summary).
    func accessibilityValue() -> String {
        SceneAccessibilitySummary.text(status: guide.label, elements: view.objectElements)
    }

    /// Destroys the render host and checks that no GPU object leaked and no lit part is left.
    func finish(_ label: String) {
        PolarWaveglassLitStillTests.finish(renderHost, label)
        #expect(drawing.gpuParts == 0, "\(label): \(drawing.gpuParts) lit parts left")
    }
}

@Suite(.serialized) @MainActor struct PolarWaveglassSessionTests {
    /// The experience id the engine uses as the digest builder's domain (`PolarWaveglassSaveTests.experienceID`).
    static let experienceID: String = "r03-g09.polar-waveglass"
    /// The seed of the session (the game is seed-independent; the catalog is bundled).
    static let seed: UInt64 = 0
    /// The session's level.
    static let levelID: String = "pw-001"
    /// The locked level opened at the stale checkpoint (catalog number 2, pw-002, as Phase Prism's).
    static let lockedNumber: Int = 2
    /// The turned lens (pw-001's one lens).
    static let lens: Int = 0
    /// The turned dial: lens 0's twist.
    static let twist: PolarVariable = PolarVariable(lens: lens, dial: .twist)
    /// The accessibility element of lens 0's twist dial (100 + 10 i + d, d 0 twist): 100.
    static let twistElementID: Int = PolarWaveglassInputTests.dialID(twist)
    /// The 12 checkpoints of clarification 3, in order.
    static let names: [String] = ["fresh", "tutorial", "stale", "drag", "voiceover", "check", "undo", "solve",
                                  "save", "restore", "watch-start", "watch-end"]
    /// The pointer moves of the sweep (`PolarWaveglassInputTests.dragMoves`).
    static let dragMoves: Int = PolarWaveglassInputTests.dragMoves
    /// The timestamp of the sweep's touch-down, seconds on the event clock.
    static let dragStart: Double = 10
    /// pw-001's start twist.
    static let startTwist: Int = 2
    /// The twist after the drag (+1).
    static let dragTwist: Int = 3
    /// The moves spent before the failed commit (the sweep's step and the VoiceOver step).
    static let movesBeforeCheck: Int = 2
    /// The source fixture written with `VC_WRITE_GOLDENS=1`.
    static let fixtureSource: URL = RegressionFixtures.sourceURL(testFile: #filePath,
                                                                  name: RegressionFixtures.sessionTranscriptName)
    /// The tail of the shared script: Phase Prism's transcript parameters (the written path, no failure after
    /// writing, a missing fixture recorded and thrown); level 1 watched, at most 80 steps.
    static let tail: PuzzleSessionTail = PuzzleSessionTail(names: names, fixture: fixtureSource, writtenName: .path,
                                                           failAfterWriting: false,
                                                           loadFailure: .recordMissingAndThrow)

    // MARK: - Helpers

    /// The input-test fixture of what `host` shows now: its level and play, the snapshot at the play setting (tier 0)
    /// and its pickables, so the input tests' `dialPoint` finds view points on it.
    static func shownFixture(_ host: PolarWaveglassSessionHost,
                             entry: PolarCurriculumEntry) throws -> PolarWaveglassInputTests.Fixture {
        let play: PolarWaveglassPlay = host.core.play
        let snapshot: PolarSceneSnapshot = try PolarWaveglassLitStillTests.scene(entry, setting: play.setting,
                                                                                 tier: PolarWaveglassSessionHost.tier)
        return PolarWaveglassInputTests.Fixture(entry: entry, level: entry.level, play: play, snapshot: snapshot,
                                                pickables: PolarWaveglassPicking.pickables(snapshot,
                                                                                           level: entry.level),
                                                tick: play.tick ?? 0)
    }

    /// Selects dial `variable` with Tab (at most one press per dial and one more, so a dial Tab never reaches stops
    /// the loop).
    static func selectDial(_ variable: PolarVariable, on host: PolarWaveglassSessionHost) throws {
        let wanted: PolarSelection = .dial(variable)
        var presses: Int = 0
        let limit: Int = PolarWaveglassInputMap.dials(host.core.play.level).count + 1
        while host.view.interaction?.selection != wanted && presses < limit {
            host.view.perform(.nextDial)
            presses += 1
        }
        try host.drain()
        #expect(host.view.interaction?.selection == wanted, "\(variable.controlID) is not selectable with Tab")
    }

    /// Whether `action` is a step of `variable` in `direction`.
    static func isStep(_ action: PolarWaveglassAction?, _ variable: PolarVariable, direction: Int) -> Bool {
        guard let action, case .step(let control, let sense, _) = action else { return false }
        return control == variable.controlID && sense == direction
    }

    /// The twist of lens `lens` in the play of `host`, or −1 when the setting has no such lens.
    static func twistValue(_ host: PolarWaveglassSessionHost) -> Int {
        let twists: [Int] = host.core.play.setting.twists
        return lens < twists.count ? twists[lens] : -1
    }

    /// The problems right after the stale tick: its cue delivered once (`none`) and the status line still showing
    /// `shown` (staleTick has no spoken text).
    static func staleProblems(_ host: PolarWaveglassSessionHost, cuesBefore: Int, shown: String) -> [String] {
        var problems: [String] = []
        let cue: String = PolarWaveglassSessionHost.cueName(.none)
        if !(host.cues.count == cuesBefore + 1 && host.cues.last == cue) {
            problems.append("stale: the refusal's cue was not delivered: \(host.cues)")
        }
        if host.shownText != shown { problems.append("stale: the stale tick shows no text") }
        return problems
    }

    // MARK: - T-R03G0909-028 (FR-007; SC-004)

    @Test func sessionMatchesThePinnedTranscript() async throws {
        let curriculum: PolarCurriculum = try PolarCurriculum.load()
        let entry: PolarCurriculumEntry = try PolarWaveglassLitStillTests.entry(Self.levelID, in: curriculum)
        let level: PolarWaveglassLevel = entry.level
        let palette: WaveglassPalette = PolarWaveglassLitStillTests.palette(entry)
        let variety: WaveglassVariety = try PolarWaveglassLitStillTests.variety(entry)
        let record: (String) -> Void = { (text: String) -> Void in Issue.record(Comment(rawValue: text)) }
        let variable: PolarVariable = Self.twist
        let solving: Int = -1
        var session: [SessionCheckpoint] = []

        // 1. fresh: the prepared core, the composed host; the tutorial is not presented yet.
        let prepared: PolarWaveglassExperienceCore = try await PolarWaveglassExperienceCore.prepare(seed: Self.seed)
        var host: PolarWaveglassSessionHost = try PolarWaveglassSessionHost(core: prepared, palette: palette,
                                                                            variety: variety, guideStarted: false)
        #expect(host.core.levelID == Self.levelID, "the session opens \(host.core.levelID)")
        #expect(host.core.play.outcome == .open && host.core.play.moves == 0, "fresh play")
        #expect(host.core.play.setting == level.startSetting, "fresh: the start setting")
        #expect(host.guide.shownText == nil, "fresh: the panel shows nothing yet")
        var witnessTurnsTheTwistBack: Bool = entry.moves.count == 2
        for move in entry.moves where !(move.variable == variable && move.direction == solving) {
            witnessTurnsTheTwistBack = false
        }
        #expect(witnessTurnsTheTwistBack, "fresh: witness \(entry.moves)")
        #expect(level.lenses.count == 1 && level.lenses[0].twistAdjustable
                && level.startSetting.twists == [Self.startTwist] && entry.target.twists == [0],
                "fresh: pw-001's lenses \(level.lenses), target \(entry.target)")
        #expect(level.budget > Self.movesBeforeCheck + 1, "fresh: budget \(level.budget)")
        let elements: [Int: UIAccessibilityElement] = SceneAccessibilityProbe.elements(of: host.view)
        #expect(elements[Self.twistElementID] != nil, "fresh: lens 1's twist element is visible")
        session.append(try host.checkpoint("fresh"))

        // 2. tutorial: the panel shows and announces step 1 of the tutorial ("turn").
        host.guideStarted = true
        host.showGuide()
        let turnText: String = PolarTutorial.text(stepID: "turn")
        #expect(host.guide.shownText == turnText, "tutorial: \(host.guide.shownText ?? "nil")")
        #expect(host.guideLog.announcements.last == turnText, "tutorial: the instruction is announced")
        session.append(try host.checkpoint("tutorial"))

        // 3. stale (shared): a solving step older than the play's tick is refused with the digest and the save
        // unchanged, as its cue only; the locked pw-002 is then refused and its text shown and announced.
        let staleMove: PolarWaveglassAction = .step(control: variable.controlID, direction: solving,
                                                    tick: (host.core.play.tick ?? 0) - 1)
        let cuesBefore: Int = host.cues.count
        let staleHost: PolarWaveglassSessionHost = host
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

        // 4. drag: a touch sweep of lens 0's twist against the solving direction through the view's handler, as
        // PolarWaveglassInputTests drives it (around the hub ring when usable, else screen x, right for +1): pending
        // (lens 0 twist, +1) and its preview before release, one step: 2 → 3.
        let interaction: PolarWaveglassInteraction = try #require(host.view.interaction)
        let camera: OrbitCamera = interaction.camera
        let shown: PolarWaveglassInputTests.Fixture = try Self.shownFixture(host, entry: entry)
        let hub: RingTwist? = PolarWaveglassInputTests.twist(shown, variable, camera: camera)
        let start: Vec2 = try #require(PolarWaveglassInputTests.dialPoint(shown, variable, camera: camera, ring: hub),
                                       "drag: a usable view point on lens 1's twist dial")
        let ring: RingTwist? = hub?.usable(at: start, touchRadius: interaction.settings.touchRadius)
        let back: Int = -solving
        let expectedPreview: PolarSetting = try #require(
            PolarWaveglassRim.stepped(level, shown.play.setting, variable: variable, direction: back),
            "drag: the rules accept a step \(back) of lens 1's twist")
        let events: [PointerEvent] = PolarWaveglassInputTests.sweep(from: start, ring: ring, direction: back,
                                                                    t0: Self.dragStart, release: true)
        let outputsBeforeDrag: Int = host.outputs.outputs.count
        var index: Int = 0
        while index < events.count {
            host.view.send(events[index])
            if index == Self.dragMoves {
                let pending: PolarPendingStep? = host.view.interaction?.pending
                #expect(pending == PolarPendingStep(variable: variable, count: back),
                        "drag: pending (lens 0 twist, \(back)): \(String(describing: pending))")
                #expect(host.view.interaction?.previewSetting(host.core.play) == expectedPreview,
                        "drag: the sweep previews the step")
            }
            index += 1
        }
        let dragActions: [PolarWaveglassAction] = host.moves(fromOutput: outputsBeforeDrag)
        try host.drain()
        #expect(dragActions.count == 1 && Self.isStep(dragActions.first, variable, direction: back),
                "drag: the sweep gave \(dragActions)")
        #expect(host.lastCode == "accepted", "drag: \(host.lastCode)")
        #expect(host.view.interaction?.pending == nil, "drag: nothing pending after release")
        #expect(host.core.play.setting == expectedPreview, "drag: setting \(host.core.play.setting)")
        #expect(Self.twistValue(host) == Self.dragTwist, "drag: the twist is \(Self.twistValue(host))")
        #expect(host.core.play.moves == 1, "drag: moves \(host.core.play.moves)")
        #expect(host.guide.shownText == PolarTutorial.text(stepID: "check"), "drag: the tutorial advances")
        session.append(try host.checkpoint("drag"))

        // 5. voiceover: accessibilityDecrement of element 100 (lens 0's twist): one accepted step −1 back to twist 2
        // (the ring of 24 wraps, so no limit refuses it).
        let element: UIAccessibilityElement? = SceneAccessibilityProbe.elements(of: host.view)[Self.twistElementID]
        #expect(element != nil, "voiceover: element \(Self.twistElementID)")
        #expect(element?.accessibilityTraits.contains(.adjustable) == true,
                "voiceover: lens 1's twist dial is adjustable")
        let expectedVoiceOver: PolarSetting? = PolarWaveglassRim.stepped(level, host.core.play.setting,
                                                                          variable: variable, direction: solving)
        #expect(expectedVoiceOver == level.startSetting, "voiceover: the decrement returns to the start setting")
        let outputsBeforeVoiceOver: Int = host.outputs.outputs.count
        element?.accessibilityDecrement()
        let voiceOverActions: [PolarWaveglassAction] = host.moves(fromOutput: outputsBeforeVoiceOver)
        try host.drain()
        #expect(voiceOverActions.count == 1 && Self.isStep(voiceOverActions.first, variable, direction: solving),
                "voiceover: \(voiceOverActions)")
        #expect(host.lastCode == "accepted", "voiceover: \(host.lastCode)")
        #expect(host.core.play.setting == expectedVoiceOver, "voiceover: setting \(host.core.play.setting)")
        #expect(Self.twistValue(host) == Self.startTwist, "voiceover: the twist is \(Self.twistValue(host))")
        #expect(host.core.play.moves == Self.movesBeforeCheck, "voiceover: moves \(host.core.play.moves)")
        session.append(try host.checkpoint("voiceover"))

        // 6. check: Check (Space) commits at twist 2: the crest misses the gate, moves remain, so the commit fails and
        // the status line names the first failure.
        #expect(host.core.play.setting != entry.target, "check: the script reached the target early")
        host.view.perform(.check)
        try host.drain()
        var failed: Bool = false
        if case .failedCommit = host.core.play.outcome { failed = true }
        #expect(host.lastCode == "accepted", "check: \(host.lastCode)")
        #expect(failed, "check: the outcome is \(host.core.play.outcome)")
        let failure: String? = PolarGuideFeedback.sentence(for: host.core.play)
        #expect(failure != nil && host.guide.shownText == failure,
                "check: the status shows \(host.guide.shownText ?? "nil"), not \(failure ?? "nil")")
        #expect(host.guideLog.announcements.last == failure, "check: the failure is announced")
        session.append(try host.checkpoint("check"))

        // 7. undo: ⌘Z restores the snapshot before the last accepted step (a commit enters no history), so the
        // VoiceOver step is undone (research D6: twist 3, one move spent, confirmed by the first run; the transcript
        // pins the whole checkpoint, so only the open play is asserted here).
        host.view.perform(.undo)
        try host.drain()
        #expect(host.lastCode == "accepted", "undo: \(host.lastCode)")
        let undoState: String = "twist \(Self.twistValue(host)), moves \(host.core.play.moves)"
        #expect(host.core.play.outcome == .open, "undo: the outcome is \(host.core.play.outcome) (\(undoState))")
        session.append(try host.checkpoint("undo"))

        // 8. solve: ⌘R restarts, Tab to lens 0's twist and ← twice (the witness), then Check: pw-001 blooms and its
        // solution is kept.
        host.view.perform(.restart)
        try host.drain()
        #expect(host.lastCode == "accepted", "solve: restart \(host.lastCode)")
        #expect(host.core.play.setting == level.startSetting && host.core.play.moves == 0,
                "solve: the restart returns to the start")
        try Self.selectDial(variable, on: host)
        var solveActions: [PolarWaveglassAction] = []
        for _ in 0..<entry.moves.count {
            let outputsBeforeStep: Int = host.outputs.outputs.count
            host.view.perform(.step(direction: solving))
            solveActions.append(contentsOf: host.moves(fromOutput: outputsBeforeStep))
            try host.drain()
            #expect(host.lastCode == "accepted", "solve: step \(host.lastCode)")
        }
        var solveSteps: Bool = solveActions.count == entry.moves.count
        for action in solveActions where !Self.isStep(action, variable, direction: solving) { solveSteps = false }
        #expect(solveSteps, "solve: the keys sent \(solveActions)")
        #expect(host.core.play.setting == entry.target, "solve: \(host.core.play.setting)")
        host.view.perform(.check)
        try host.drain()
        #expect(host.lastCode == "accepted", "solve: \(host.lastCode)")
        #expect(host.core.play.outcome == .solved, "solve: the outcome is \(host.core.play.outcome)")
        #expect(host.core.progress.solved.contains(Self.levelID), "solve: the solve is recorded")
        let kept: KeptSolution<PolarWaveglassAction>? = host.core.keptSolution(level: Self.levelID)
        #expect(kept != nil, "solve: no kept solution")
        #expect(kept?.moves == host.core.play.moves, "solve: kept \(String(describing: kept))")
        #expect(host.core.outcome?.code == PuzzleCoreParts.solvedCode, "solve: outcome")
        session.append(try host.checkpoint("solve"))

        // 9 … 12 and the transcript (shared): save, restore into a new core and host, watch-start, watch-end; the
        // 12 names checked and the transcript compared (or written with VC_WRITE_GOLDENS=1).
        try PuzzleSessionScript.saveRestoreWatch(
            host: &host, session: &session, seed: Self.seed, watchCount: kept?.actions.count, tail: Self.tail,
            makeHost: { (core: PolarWaveglassExperienceCore) throws -> PolarWaveglassSessionHost in
                try PolarWaveglassSessionHost(core: core, palette: palette, variety: variety, guideStarted: true)
            },
            sameShown: { (watched: PolarPlayState, saved: PolarPlayState) -> Bool in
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
