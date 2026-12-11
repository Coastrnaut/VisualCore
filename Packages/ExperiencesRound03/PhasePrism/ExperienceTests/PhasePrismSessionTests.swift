// PhasePrismSessionTests — feature R03-G08-09 T-R03G0809-025 (agent F) (FR-R03G0809-007; SC-R03G0809-004; US3;
// spec clarification 3; research D6; data-model.md §Session transcript; plan "Analysis amendments" L4). One scripted
// session on one simulator host joins the input view (`PhasePrismInputView`, 390 × 844 points, the input tests'
// viewport), the experience core (`PhasePrismExperienceCore`, seed 0, pp-001, driven by the shared `CoreDriver`), the
// guide panel (`PhasePrismGuideView`, the status line) and the lit drawing (`PhasePrismLitDrawing`, tier 0, beat 0,
// the level's palette, the interaction's camera) and runs 12 checkpoints in this order, Bessel Fountain's session of
// R03-G07-09 in the Prism's terms:
//   fresh, tutorial, stale, drag, voiceover, check, undo, solve, save, restore, watch-start, watch-end.
// The host plays the presenter's part (no presenter before X-R03-G08): every output of the input view is drained in
// order, its feedback is presented (cues recorded, an announcement taken as the status text) and its actions are
// applied to the core as `ExperienceAction`s (`prism.phase` [chamber, direction], `prism.harmonic` [packet,
// direction], `play.undo`, `play.redo`, `play.restart`, `play.commit`); a refusal of the rules is turned into feedback
// with `PhasePrismInteraction.rejected(_:action:state:)` (cue, then the announcement when the reason has one), and the
// view is updated with the snapshot of the preview or play setting, the play state and the next tick (the driver's
// tick + 1). Other controls (`level.open`, `watch.*`) go through `CoreDriver.act`. The status line shows, by priority,
// the last spoken text (a refusal or a reading), the watching text ("Step p of n") or
// `PrismGuideFeedback.sentence(for:level:)` of the play, over the tutorial instruction (`PrismTutorial.instruction`)
// once the panel has been presented (pp-001 has no idea card). Clues follow the standard settings resolved against
// the fixed standard system flags (`GuideSystemFlags.standard`), never the simulator's own accessibility settings, so
// the frame is reproducible. No celebration is set (the drawing's default factor 1).
// Script (pp-001: one adjustable chamber at phase 1, target phase 2, one packet with the one allowed harmonic 1, budget
// 5, no traps; its one certified move is chamber 0 by +1):
//   - stale (shared `PuzzleSessionScript.staleAndLocked`): the solving turn at tick lastTick − 1 is refused
//     `r03-g08.staleTick` silently by design (cue `none`, no text), then the locked pp-002 (`lockedNumber` 2) is
//     refused `r03-g08.locked` with its text shown and announced; both leave the digest and the save unchanged;
//   - drag: a touch sweep of chamber 0's dial through the view's internal `send(_:)` against the solving direction
//     (around the chamber's hub ring when it is usable at the touch-down point, else along screen x, to the left for
//     −1; 6 moves of a quarter step travel each, clamped to one step; the sweep of `PhasePrismInputTests`): pending
//     (chamber 0, −1) and its preview (phase 0) before release, one `.phase(chamber: 0, direction: −1)` on release;
//   - voiceover: `accessibilityIncrement()` of chamber 0's element (0): one `.phase(chamber: 0, direction: +1)` back
//     to phase 1, two moves spent (the dial wraps on its ring of 4, so no limit refuses it);
//   - check: Check (Space) commits at phase 1: the bead stays dark, the outcome is `failedCommit(beadDim)` and the
//     status line names the dark bead (`PrismGuideFeedback.sentence`);
//   - undo: ⌘Z restores the snapshot before the last accepted turn (a commit is not undoable): phase 0, one move spent,
//     outcome open (research D6; confirmed by the first run and recorded by the lead in T-R03G0809-026; the
//     transcript fixture is the oracle of the whole checkpoint);
//   - solve: ⌘R restarts, Tab to chamber 0, → (the solving turn +1), then Check: pp-001 shines and its solution is
//     kept;
//   - save, restore, watch-start, watch-end and the transcript tail: the shared
//     `PuzzleSessionScript.saveRestoreWatch`.
// At each checkpoint the session records, with the shared `SessionCheckpoint` (VisualCoreTestSupport):
//   - core: the state digest hex (`CoreDriver.digest(domain:)` with the experience id "r03-g08.phase-prism" as builder
//     domain, as `PhasePrismSaveTests` computes it; the core writes its own domain "r03-g08.phase-prism.v2" first);
//   - frame: the SHA-256 hex of the RGBA bytes of a 128 × 128 lit frame of what the player sees (the preview or play
//     setting with the selection highlighted at `highlightGain`, or the watched setting while watching);
//   - accessibility: "status: <the status label's text>" and, per object element of the input view (pp-001: chamber
//     0, source 100, ring 1000), " | <label>: <accessibility value>", so the Prism's readings are pinned too.
// Each checkpoint prints `SessionCheckpoint.probe(code:)` with the host's last result code. The checkpoints are
// compared with `Fixtures/session-transcript.json` (schema 1) by the shared `SessionTranscript.checkOrWrite` with
// Bessel Fountain's parameters (the written path, no failure after writing, a missing fixture recorded and thrown);
// with `VC_WRITE_GOLDENS=1` the transcript is written to the source fixture instead. Every refusal leaves the digest
// unchanged; every refusal with a text is shown and announced. Every host is destroyed with no leaked GPU object and
// no lit part left. No clock, no random source, no wall-clock assertion. Explicit types, plain loops.
#if os(iOS)
import Foundation
import PhasePrismCore
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreSimulation
import VisualCoreTestSupport
import VisualCoreUI
@testable import PhasePrismExperience
@testable import PhasePrismScene

/// The input view, the experience core, the guide panel and the lit drawing of one session (test only). The host
/// does what the presenter will do: drain the view's outputs, apply their actions to the core, report refusals and
/// update the view, the status line and the drawing. It hands itself to the shared session script
/// (`PuzzleSessionHosting`) and takes the shared presenter defaults (`PuzzleSessionTestHosting`).
@MainActor final class PhasePrismSessionHost: PuzzleSessionHosting, PuzzleSessionTestHosting {
    /// The viewport of the input view, points (portrait, `PhasePrismInputTests.viewport`).
    static let viewport: Vec2 = PhasePrismInputTests.viewport
    /// The guide panel's frame, points.
    static let guideFrame: CGRect = CGRect(x: 0, y: 0, width: 390, height: 240)
    /// The frame edge in pixels (clarification 3).
    static let frameSize: Int = 128
    /// The beat of every drawn frame (clarification 3).
    static let beat: Int = 0
    /// The quality tier of every drawn frame (the richest look).
    static let tier: Int = 0

    /// The core and the tick of its last action (the shared driver).
    private(set) var driver: CoreDriver<PhasePrismExperienceCore>
    /// The input view under test.
    let view: PhasePrismInputView
    /// The guide panel (the status line).
    let guide: PhasePrismGuideView
    /// Every output the input view has delivered (the shared `SceneOutputLog`).
    let outputs: PrismOutputLog
    /// What the guide panel announced.
    let guideLog: PrismGuideLog
    /// The lit drawing of the checkpoint frames.
    let drawing: PhasePrismLitDrawing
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
    var core: PhasePrismExperienceCore { driver.core }
    /// The text the status line shows now.
    var shownText: String? { guide.shownText }
    /// The last text the guide panel announced.
    var lastAnnouncement: String? { guideLog.announcements.last }
    /// Whether the input view has a selection.
    var hasSelection: Bool { view.interaction?.selection != nil }

    /// A host over `core` at its play, drawn over the backdrop of `palette` (the level's curriculum palette): the
    /// play's setting frames the interaction and the drawing.
    init(core: PhasePrismExperienceCore, palette: PrismPalette, guideStarted: Bool) throws {
        let level: PhasePrismLevel = core.play.level
        let tier0: PrismLook = try PrismLookTable.standard.look(tier: Self.tier)
        let inputView: PhasePrismInputView = PhasePrismInputView()
        let log: PrismOutputLog = inputView.mountForTesting(viewport: Self.viewport)
        let announced: PrismGuideLog = PrismGuideLog()
        let panel: PhasePrismGuideView = PhasePrismGuideView()
        panel.announcer = { (text: String) in announced.announcements.append(text) }
        panel.frame = Self.guideFrame
        panel.layoutIfNeeded()
        let lit: PhasePrismLitDrawing = try PhasePrismLitDrawing(level: level, setting: core.playState.setting,
                                                                 look: tier0, palette: palette, reduceFlashing: false)
        lit.setBeat(Self.beat)
        self.driver = CoreDriver<PhasePrismExperienceCore>(core: core, tick: core.playState.lastTick)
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

    /// The engine's action for a play action of the input view: a phase turn is `prism.phase [chamber, direction]`,
    /// a harmonic step `prism.harmonic [packet, direction]`, the others the shared `play.*` controls.
    static func experienceAction(_ move: PhasePrismAction) -> ExperienceAction {
        switch move {
        case .phase(let chamber, let direction, let tick):
            return ExperienceAction(control: "prism.phase", values: [Double(chamber), Double(direction)], step: tick)
        case .harmonic(let packet, let direction, let tick):
            return ExperienceAction(control: "prism.harmonic", values: [Double(packet), Double(direction)],
                                    step: tick)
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
    // the play actions, send the other controls and take the checkpoints; the members below are the game's part.

    /// Every output the input view has sent, in order (`PuzzleSessionTestHosting`).
    var recordedOutputs: [PrismInteractionOutput] { outputs.outputs }

    /// The play actions of `output`, in order (`PuzzleSessionTestHosting`).
    func moves(of output: PrismInteractionOutput) -> [PhasePrismAction] {
        output.actions
    }

    /// Presents the feedback of `output` (`PuzzleSessionTestHosting`).
    func presentFeedback(of output: PrismInteractionOutput) {
        present(output.feedback)
    }

    /// Sends `action` to the driven core (`PuzzleSessionTestHosting`).
    func applyToCore(_ action: ExperienceAction) -> ActionResult {
        driver.core.apply(action)
    }

    /// Moves the driver's tick up to the accepted action's (`PuzzleSessionTestHosting`).
    func advanceTick(after move: PhasePrismAction) {
        driver.tick = max(driver.tick, move.tick)
    }

    /// The core refused without a change, so the same play refuses the same action with the typed reason, which
    /// `PhasePrismInteraction.rejected(_:action:state:)` turns into feedback (`PuzzleSessionTestHosting`).
    func reportRefusal(of move: PhasePrismAction) {
        var probe: PhasePrismPlay = core.play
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

    /// The name of `cue` as the session records it: its raw value ("shakeDial", "lockDial", "flashBudget" or
    /// "none").
    static func cueName(_ cue: PrismCue) -> String {
        cue.rawValue
    }

    /// Records the cues and takes the announcement of `feedback` as the spoken text.
    func present(_ feedback: [PrismFeedback]) {
        for item in feedback {
            switch item {
            case .cue(let cue):
                cues.append(Self.cueName(cue))
            case .announce(let text):
                refusalText = text
            }
        }
    }

    /// The tutorial events of R03-G08-07 (`PrismTutorial.event(for:)`): an accepted turn completes step `turn`; a
    /// solve of pp-001 completes step `check`. Other actions complete nothing.
    func advanceTutorial(after move: PhasePrismAction) {
        switch move {
        case .phase, .harmonic:
            if tutorialStep == 0 { tutorialStep = 1 }
        case .commit:
            if tutorialStep == 1, core.levelID == "pp-001", core.playState.outcome == .solved { tutorialStep = 2 }
        case .undo, .redo, .restart:
            break
        }
    }

    /// Hands the view the snapshot of the preview or play setting, the play state and the next tick, and refreshes
    /// the panel.
    func sync() throws {
        let state: PrismPlayState = core.playState
        let level: PhasePrismLevel = core.play.level
        let setting: PrismSetting = view.interaction?.previewSetting(state) ?? state.setting
        let snapshot: PrismSceneSnapshot = try PhasePrismSceneCompiler.compile(level, setting: setting,
                                                                               tier: Self.tier)
        view.update(level: level, snapshot: snapshot, state: state, tick: driver.tick + 1)
        showGuide()
    }

    /// Shows the spoken, watching or status sentence over the tutorial instruction once the panel is presented.
    func showGuide() {
        guard guideStarted else { return }
        let enabled: Bool = core.settings.tutorial
        let instruction: String? = PrismTutorial.instruction(
            progress: PrismTutorial.restore(step: tutorialStep), levelID: core.levelID, enabled: enabled)
        let card: String? = PrismTutorial.ideaCard(levelID: core.levelID, progress: core.progress, enabled: enabled)
        let status: String? = PrismGuideFeedback.sentence(for: core.play, level: core.play.level)
        let feedback: String? = refusalText ?? core.watchText ?? status
        guide.show(instruction: instruction, card: card, feedback: feedback)
    }

    // MARK: Checkpoint values

    /// The state digest of the core as the engine computes it (builder domain the experience id).
    func coreDigest() throws -> String {
        try driver.digest(domain: PhasePrismSessionTests.experienceID)
    }

    /// The SHA-256 hex of the RGBA bytes of the 128 × 128 lit frame of what the player sees now.
    func frameDigest(_ label: String) throws -> String {
        let setting: PrismSetting
        var selection: PrismSelection? = nil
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
    /// element's label and value (chambers, sources, rings, cages), in the view's element order.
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
        PhasePrismLitStillTests.finish(renderHost, label)
        #expect(drawing.gpuParts == 0, "\(label): \(drawing.gpuParts) lit parts left")
    }
}

@Suite(.serialized) @MainActor struct PhasePrismSessionTests {
    /// The experience id the engine uses as the digest builder's domain (`PhasePrismSaveTests.experienceID`).
    static let experienceID: String = "r03-g08.phase-prism"
    /// The seed of the session (the game is seed-independent; the catalog is bundled).
    static let seed: UInt64 = 0
    /// The session's level.
    static let levelID: String = "pp-001"
    /// The locked level opened at the stale checkpoint (catalog number 2, as Bessel Fountain's).
    static let lockedNumber: Int = 2
    /// The turned chamber (pp-001's one chamber).
    static let chamber: Int = 0
    /// The accessibility element of chamber 0's dial (element id = chamber index).
    static let chamberElementID: Int = PhasePrismInputTests.pickID(.chamber(chamber))
    /// The 12 checkpoints of clarification 3, in order.
    static let names: [String] = ["fresh", "tutorial", "stale", "drag", "voiceover", "check", "undo", "solve",
                                  "save", "restore", "watch-start", "watch-end"]
    /// The pointer moves of the sweep (`PhasePrismInputTests.dragMoves`).
    static let dragMoves: Int = PhasePrismInputTests.dragMoves
    /// The timestamp of the sweep's touch-down, seconds on the event clock.
    static let dragStart: Double = 10
    /// The moves spent before the failed commit (the sweep's turn and the VoiceOver turn).
    static let movesBeforeCheck: Int = 2
    /// The moves spent after the undo (research D6: the snapshot before the VoiceOver turn).
    static let movesAfterUndo: Int = 1
    /// The source fixture written with `VC_WRITE_GOLDENS=1`.
    static let fixtureSource: URL = RegressionFixtures.sourceURL(testFile: #filePath,
                                                                  name: RegressionFixtures.sessionTranscriptName)
    /// The tail of the shared script: Bessel Fountain's transcript parameters (the written path, no failure after
    /// writing, a missing fixture recorded and thrown); level 1 watched, at most 80 steps.
    static let tail: PuzzleSessionTail = PuzzleSessionTail(names: names, fixture: fixtureSource, writtenName: .path,
                                                           failAfterWriting: false,
                                                           loadFailure: .recordMissingAndThrow)

    // MARK: - Helpers

    /// The actions of the outputs of `host` from index `start` on, in order.
    static func actions(of host: PhasePrismSessionHost, from start: Int) -> [PhasePrismAction] {
        var out: [PhasePrismAction] = []
        var index: Int = start
        while index < host.outputs.outputs.count {
            out.append(contentsOf: host.outputs.outputs[index].actions)
            index += 1
        }
        return out
    }

    /// The input-test fixture of what `host` shows now: its level and play state, the snapshot at the play setting
    /// (tier 0) and its pickables, so the input tests' `dialPoint` finds view points on it.
    static func shownFixture(_ host: PhasePrismSessionHost,
                             entry: PrismCurriculumEntry) throws -> PhasePrismInputTests.Fixture {
        let state: PrismPlayState = host.core.playState
        let snapshot: PrismSceneSnapshot = try PhasePrismLitStillTests.scene(entry, setting: state.setting,
                                                                             tier: PhasePrismSessionHost.tier)
        return PhasePrismInputTests.Fixture(entry: entry, level: entry.level, state: state, snapshot: snapshot,
                                            pickables: PhasePrismPicking.pickables(snapshot))
    }

    /// Selects chamber `chamber` with Tab (at most one press per chamber and one more, so a chamber Tab never
    /// reaches stops the loop).
    static func selectChamber(_ chamber: Int, on host: PhasePrismSessionHost) throws {
        let wanted: PrismSelection = .dial(.chamber(chamber))
        var presses: Int = 0
        let limit: Int = host.core.play.level.chambers.count + 1
        while host.view.interaction?.selection != wanted && presses < limit {
            host.view.perform(.nextChamber)
            presses += 1
        }
        try host.drain()
        #expect(host.view.interaction?.selection == wanted, "chamber \(chamber + 1) is not selectable with Tab")
    }

    /// Whether `action` is a phase turn of `chamber` in `direction`.
    static func isPhaseTurn(_ action: PhasePrismAction?, chamber: Int, direction: Int) -> Bool {
        guard let action, case .phase(let turned, let sense, _) = action else { return false }
        return turned == chamber && sense == direction
    }

    /// The problems right after the stale tick: its cue delivered once (`none`) and the status line still showing
    /// `shown` (staleTick has no spoken text).
    static func staleProblems(_ host: PhasePrismSessionHost, cuesBefore: Int, shown: String) -> [String] {
        var problems: [String] = []
        let cue: String = PhasePrismSessionHost.cueName(.none)
        if !(host.cues.count == cuesBefore + 1 && host.cues.last == cue) {
            problems.append("stale: the refusal's cue was not delivered: \(host.cues)")
        }
        if host.shownText != shown { problems.append("stale: the stale tick shows no text") }
        return problems
    }

    // MARK: - T-R03G0809-025 (FR-007; SC-004)

    @Test func sessionMatchesThePinnedTranscript() async throws {
        let curriculum: PrismCurriculum = try PrismCurriculum.load()
        let entry: PrismCurriculumEntry = try PhasePrismLitStillTests.entry(Self.levelID, in: curriculum)
        let level: PhasePrismLevel = entry.level
        let palette: PrismPalette = PhasePrismLitStillTests.palette(entry)
        let record: (String) -> Void = { (text: String) -> Void in Issue.record(Comment(rawValue: text)) }
        let solving: PrismMove = try #require(entry.moves.first, "pp-001's witness turns a dial")
        let chamber: Int = Self.chamber
        let variable: PrismVariable = .chamber(chamber)
        var session: [SessionCheckpoint] = []

        // 1. fresh: the prepared core, the composed host; the tutorial is not presented yet.
        let prepared: PhasePrismExperienceCore = try await PhasePrismExperienceCore.prepare(seed: Self.seed)
        var host: PhasePrismSessionHost = try PhasePrismSessionHost(core: prepared, palette: palette,
                                                                    guideStarted: false)
        #expect(host.core.levelID == Self.levelID, "the session opens \(host.core.levelID)")
        #expect(host.core.playState.outcome == .open && host.core.playState.moves == 0, "fresh play")
        #expect(host.core.playState.setting == level.startSetting, "fresh: the start setting")
        #expect(host.guide.shownText == nil, "fresh: the panel shows nothing yet")
        #expect(entry.moves.count == 1 && solving.variable == variable && solving.direction == 1,
                "fresh: witness \(entry.moves)")
        #expect(level.chambers.count == 1 && level.chambers[0].adjustable && level.startSetting.phases == [1]
                && entry.target.phases == [2], "fresh: pp-001's chambers \(level.chambers), target \(entry.target)")
        #expect(level.packets.count == 1 && !level.packets[0].isAdjustable && level.traps.isEmpty,
                "fresh: pp-001's packets \(level.packets), traps \(level.traps)")
        #expect(level.budget > Self.movesBeforeCheck + 1, "fresh: budget \(level.budget)")
        let elements: [Int: UIAccessibilityElement] = SceneAccessibilityProbe.elements(of: host.view)
        #expect(elements[Self.chamberElementID] != nil, "fresh: chamber \(chamber + 1)'s element is visible")
        session.append(try host.checkpoint("fresh"))

        // 2. tutorial: the panel shows and announces step 1 of the tutorial ("turn").
        host.guideStarted = true
        host.showGuide()
        let turnText: String = PrismTutorial.text(stepID: "turn")
        #expect(host.guide.shownText == turnText, "tutorial: \(host.guide.shownText ?? "nil")")
        #expect(host.guideLog.announcements.last == turnText, "tutorial: the instruction is announced")
        session.append(try host.checkpoint("tutorial"))

        // 3. stale (shared): the solving turn older than the play's last tick is refused with the digest and the
        // save unchanged, as its cue only; the locked pp-002 is then refused and its text shown and announced.
        let staleMove: PhasePrismAction = .phase(chamber: chamber, direction: solving.direction,
                                                 tick: host.core.playState.lastTick - 1)
        let cuesBefore: Int = host.cues.count
        let staleHost: PhasePrismSessionHost = host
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

        // 4. drag: a touch sweep of chamber 0's dial against the solving direction through the view's internal
        // handler, as PhasePrismInputTests drives it (around the hub ring when usable, else screen x, left for −1):
        // pending (chamber 0, −1) and its preview before release, one turn.
        let interaction: PhasePrismInteraction = try #require(host.view.interaction)
        let camera: OrbitCamera = interaction.camera
        let shown: PhasePrismInputTests.Fixture = try Self.shownFixture(host, entry: entry)
        let hub: RingTwist? = PhasePrismInputTests.twist(shown, variable, camera: camera)
        let start: Vec2 = try #require(PhasePrismInputTests.dialPoint(shown, variable, camera: camera, ring: hub),
                                       "drag: a usable view point on chamber \(chamber + 1)'s dial")
        let ring: RingTwist? = hub?.usable(at: start, touchRadius: interaction.settings.touchRadius)
        let back: Int = -solving.direction
        let expectedPreview: PrismSetting = try #require(
            PhasePrismCrystal.stepped(level, shown.state.setting, variable: variable, direction: back),
            "drag: the rules accept a turn \(back) of chamber \(chamber + 1)")
        let events: [PointerEvent] = PhasePrismInputTests.sweep(from: start, ring: ring, direction: back,
                                                                t0: Self.dragStart, release: true)
        let outputsBeforeDrag: Int = host.outputs.outputs.count
        var index: Int = 0
        while index < events.count {
            host.view.send(events[index])
            if index == events.count - 2 {
                let pending: PrismPendingStep? = host.view.interaction?.pending
                #expect(pending == PrismPendingStep(variable: variable, count: back),
                        "drag: pending (chamber \(chamber), \(back)): \(String(describing: pending))")
                #expect(host.view.interaction?.previewSetting(host.core.playState) == expectedPreview,
                        "drag: the sweep previews the turn")
            }
            index += 1
        }
        let dragActions: [PhasePrismAction] = Self.actions(of: host, from: outputsBeforeDrag)
        try host.drain()
        #expect(dragActions.count == 1 && Self.isPhaseTurn(dragActions.first, chamber: chamber, direction: back),
                "drag: the sweep gave \(dragActions)")
        #expect(host.lastCode == "accepted", "drag: \(host.lastCode)")
        #expect(host.view.interaction?.pending == nil, "drag: nothing pending after release")
        #expect(host.core.playState.setting == expectedPreview, "drag: setting \(host.core.playState.setting)")
        #expect(host.core.playState.setting.phases[chamber] == 0, "drag: the phase is 0")
        #expect(host.core.playState.moves == 1, "drag: moves \(host.core.playState.moves)")
        #expect(host.guide.shownText == PrismTutorial.text(stepID: "check"), "drag: the tutorial advances")
        session.append(try host.checkpoint("drag"))

        // 5. voiceover: accessibilityIncrement of chamber 0's element: one accepted turn +1 back to phase 1 (the
        // ring of 4 wraps, so no limit refuses it).
        let element: UIAccessibilityElement? = SceneAccessibilityProbe.elements(of: host.view)[Self.chamberElementID]
        #expect(element != nil, "voiceover: element \(Self.chamberElementID)")
        #expect(element?.accessibilityTraits.contains(.adjustable) == true,
                "voiceover: chamber \(chamber + 1)'s dial is adjustable")
        let settingBeforeVoiceOver: PrismSetting = host.core.playState.setting
        let expectedVoiceOver: PrismSetting? = PhasePrismCrystal.stepped(level, settingBeforeVoiceOver,
                                                                         variable: variable,
                                                                         direction: solving.direction)
        #expect(expectedVoiceOver == level.startSetting, "voiceover: the increment returns to the start setting")
        let outputsBeforeVoiceOver: Int = host.outputs.outputs.count
        element?.accessibilityIncrement()
        let voiceOverActions: [PhasePrismAction] = Self.actions(of: host, from: outputsBeforeVoiceOver)
        try host.drain()
        #expect(voiceOverActions.count == 1
                && Self.isPhaseTurn(voiceOverActions.first, chamber: chamber, direction: solving.direction),
                "voiceover: \(voiceOverActions)")
        #expect(host.lastCode == "accepted", "voiceover: \(host.lastCode)")
        #expect(host.core.playState.setting == expectedVoiceOver, "voiceover: setting \(host.core.playState.setting)")
        #expect(host.core.playState.moves == Self.movesBeforeCheck, "voiceover: moves \(host.core.playState.moves)")
        session.append(try host.checkpoint("voiceover"))

        // 6. check: Check (Space) commits at phase 1: the bead stays dark, moves remain, so the commit fails and the
        // status line names the dark bead.
        #expect(host.core.playState.setting != entry.target, "check: the script reached the target early")
        host.view.perform(.check)
        try host.drain()
        var darkBead: (packet: Int, layer: Int, lane: Int)? = nil
        if case .failedCommit(.beadDim(let packet, let layer, let lane, _, _)) = host.core.playState.outcome {
            darkBead = (packet, layer, lane)
        }
        #expect(host.lastCode == "accepted", "check: \(host.lastCode)")
        #expect(darkBead != nil && darkBead?.packet == 0, "check: the outcome is \(host.core.playState.outcome)")
        let failure: String? = PrismGuideFeedback.sentence(for: host.core.play, level: level)
        #expect(failure != nil && host.guide.shownText == failure,
                "check: the status shows \(host.guide.shownText ?? "nil"), not \(failure ?? "nil")")
        if let darkBead {
            #expect(failure?.contains("bead at layer \(darkBead.layer), lane \(darkBead.lane)") == true,
                    "check: the status names the dark bead")
        }
        #expect(host.guideLog.announcements.last == failure, "check: the failure is announced")
        session.append(try host.checkpoint("check"))

        // 7. undo: ⌘Z restores the snapshot before the last accepted turn (a commit is not undoable): the sweep's
        // setting (phase 0), one move spent, open (research D6; the transcript pins the whole checkpoint).
        host.view.perform(.undo)
        try host.drain()
        #expect(host.lastCode == "accepted", "undo: \(host.lastCode)")
        #expect(host.core.playState.outcome == .open, "undo: the outcome is \(host.core.playState.outcome)")
        #expect(host.core.playState.setting == expectedPreview
                && host.core.playState.moves == Self.movesAfterUndo,
                "undo: setting \(host.core.playState.setting), moves \(host.core.playState.moves)")
        session.append(try host.checkpoint("undo"))

        // 8. solve: ⌘R restarts, Tab to chamber 0 and → (the solving turn +1), then Check: pp-001 shines and its
        // solution is kept.
        host.view.perform(.restart)
        try host.drain()
        #expect(host.lastCode == "accepted", "solve: restart \(host.lastCode)")
        #expect(host.core.playState.setting == level.startSetting && host.core.playState.moves == 0,
                "solve: the restart returns to the start")
        try Self.selectChamber(chamber, on: host)
        let outputsBeforeSolve: Int = host.outputs.outputs.count
        host.view.perform(.step(direction: solving.direction))
        let solveActions: [PhasePrismAction] = Self.actions(of: host, from: outputsBeforeSolve)
        try host.drain()
        #expect(solveActions.count == 1
                && Self.isPhaseTurn(solveActions.first, chamber: chamber, direction: solving.direction),
                "solve: the keys sent \(solveActions)")
        #expect(host.core.playState.setting == entry.target, "solve: \(host.core.playState.setting)")
        host.view.perform(.check)
        try host.drain()
        #expect(host.lastCode == "accepted", "solve: \(host.lastCode)")
        #expect(host.core.playState.outcome == .solved, "solve: the outcome is \(host.core.playState.outcome)")
        #expect(host.core.progress.solved.contains(Self.levelID), "solve: the solve is recorded")
        let kept: PrismKeptSolution? = host.core.keptSolution(level: Self.levelID)
        #expect(kept != nil, "solve: no kept solution")
        #expect(kept?.moves == host.core.playState.moves, "solve: kept \(String(describing: kept))")
        #expect(host.core.outcome?.code == PuzzleCoreParts.solvedCode, "solve: outcome")
        session.append(try host.checkpoint("solve"))

        // 9 … 12 and the transcript (shared): save, restore into a new core and host, watch-start, watch-end; the
        // 12 names checked and the transcript compared (or written with VC_WRITE_GOLDENS=1).
        try PuzzleSessionScript.saveRestoreWatch(
            host: &host, session: &session, seed: Self.seed, watchCount: kept?.actions.count, tail: Self.tail,
            makeHost: { (core: PhasePrismExperienceCore) throws -> PhasePrismSessionHost in
                try PhasePrismSessionHost(core: core, palette: palette, guideStarted: true)
            },
            sameShown: { (watched: PrismPlayState, saved: PrismPlayState) -> Bool in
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
