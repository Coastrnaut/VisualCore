// ColorVaultsSessionTests — feature R03-G16-09 T-R03G1609-020, T-R03G1609-021 (agent G) (US4; FR-R03G1609-009, 011;
// SC-R03G1609-005; research D5, D8; data-model.md §7; contracts/regression.md §5). One scripted session on the iOS
// simulator joins the input view (`ColorVaultsInputView`, 390 × 844 points), the experience core
// (`ColorVaultsExperienceCore`, seed 0, cv-001, driven by the shared `CoreDriver`), the guide panel
// (`ColorVaultsGuideView`, 390 × 240 points) and the lit drawing (`ColorVaultsLitDrawing`, tier 0, beat 0, 128 × 128
// pixels) and runs 12 checkpoints in this order:
//   fresh, tutorial, stale, drag, voiceover, check, undo, solve, save, restore, watch-start, watch-end.
// The host plays the presenter's part (no presenter before X-R03-G16): every output of the input view is drained
// in order, its feedback is presented and its actions are applied to the core as `ExperienceAction`s (`vault.turn`
// [gate, direction] and the shared `play.*`); a refusal of the rules becomes feedback through
// `ColorVaultsInteraction.rejected(_:action:play:)`; then the view gets the snapshot of the previewed or played
// setting, the play and the next tick. The status line shows the last spoken text, the watching text or
// `VaultGuideFeedback.sentence(for:)`, over the tutorial instruction once the panel was presented. As the input view
// does not call `ColorVaultsInteraction.accepted(_:play:)`, the host does not either, so only the panel's sentences are
// announced after an accepted action. The host sends no guide record (`guide.card`, `guide.step`: R03-G16-10).
// Script (cv-001: source hue 3, chamber 1 wants hue 6, gate 1 with a filter of hues 11, 0 and 1, start step 0,
// budget 7, witness three turns g1 +1):
//   - stale (shared `PuzzleSessionScript.staleAndLocked`): a turn at tick −1 is refused `r03-g16.staleTick` with the
//     cue `none` and no text; `level.open [2]` is refused `r03-g16.locked`, its text shown and announced; digest
//     and save are unchanged after each;
//   - drag: a sweep of gate 1 by −1 through the view's `send(_:)` (down at 10 s, 6 moves, up): the pending turn and its
//     preview (step 11) before release, one turn on release;
//   - voiceover: `accessibilityIncrement()` of element 201: step 0 again, two moves;
//   - check: Space at step 0: chamber 1 is astray and the wall 0-1 clashes; the panel's sentence names both;
//   - undo: ⌘Z goes back over the VoiceOver turn (a check adds no undo step): step 11, one move, the sentence is gone;
//   - solve: ⌘R, Tab to gate 1, → three times, Space: solved at step 3, cv-001 kept with 4 actions, level 2 open;
//   - save, restore, watch-start, watch-end and the transcript: the shared `PuzzleSessionScript.saveRestoreWatch`.
// A checkpoint (`SessionCheckpoint`) holds the core's state digest (builder domain "r03-g16.color-vaults"), the SHA-256
// of the RGBA bytes of the lit frame the player sees and the text of the status line and every object element. They are
// compared with `Fixtures/session-transcript.json` (schema 1); with `VC_WRITE_GOLDENS=1` they are written to the source
// fixture instead. Plain expectations hold the states of every step, so a write run cannot pin a wrong session.
// Nothing here calls an XCTest helper that asserts (research D5); leaks are checked with `#expect`. No clock, no
// random source, no wall-clock assertion. Explicit types, plain loops.
#if os(iOS)
import ColorVaultsCore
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
@testable import ColorVaultsExperience
@testable import ColorVaultsScene

/// The input view, the experience core, the guide panel and the lit drawing of one session (test only). The host does
/// what the presenter will do: drain the view's outputs, apply their actions to the core, report refusals and update
/// the view, the status line and the drawing. It hands itself to the shared session script (`PuzzleSessionHosting`) and
/// takes the shared presenter defaults (`PuzzleSessionTestHosting`).
@MainActor final class ColorVaultsSessionHost: PuzzleSessionHosting, PuzzleSessionTestHosting {
    /// The viewport of the input view, points (portrait, `ColorVaultsInputTests.viewport`, 390 × 844).
    static let viewport: Vec2 = ColorVaultsInputTests.viewport
    /// The guide panel's frame, points.
    static let guideFrame: CGRect = CGRect(x: 0, y: 0, width: 390, height: 240)
    /// The frame edge in pixels.
    static let frameSize: Int = 128
    /// The beat of every drawn frame.
    static let beat: Int = 0
    /// The quality tier of every drawn frame (the richest look).
    static let tier: Int = 0

    /// The core and the tick of its last action (the shared driver).
    private(set) var driver: CoreDriver<ColorVaultsExperienceCore>
    /// The input view under test.
    let view: ColorVaultsInputView
    /// The guide panel (the status line).
    let guide: ColorVaultsGuideView
    /// Every output the input view has delivered.
    let outputs: SceneOutputLog<VaultInteractionOutput>
    /// What the guide panel announced.
    let announcements: SceneOutputLog<String>
    /// The lit drawing of the checkpoint frames.
    let drawing: ColorVaultsLitDrawing
    /// The render host of the lit drawing.
    let renderHost: RenderHost
    /// The guide settings resolved against the fixed standard system flags.
    let comfort: GuideComfort
    /// The tutorial step shown (0 turn, 1 check, 2 ring, 3 free), from the core's progress and the accepted events.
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
    var core: ColorVaultsExperienceCore { driver.core }
    /// The text the status line shows now.
    var shownText: String? { guide.shownText }
    /// The last text the guide panel announced.
    var lastAnnouncement: String? { announcements.outputs.last }
    /// Whether the input view has a selection.
    var hasSelection: Bool { view.interaction?.selection != nil }

    /// A host over `core` at its play, with the level's palette and variety (its curriculum values).
    init(core: ColorVaultsExperienceCore, palette: VaultPalette, variety: VaultVariety, guideStarted: Bool) throws {
        let level: ColorVaultsLevel = core.play.level
        let look: VaultLook = try VaultLookTable.standard.look(tier: Self.tier)
        let inputView: ColorVaultsInputView = ColorVaultsInputView()
        let log: SceneOutputLog<VaultInteractionOutput> = inputView.mountForTesting(viewport: Self.viewport)
        let announced: SceneOutputLog<String> = SceneOutputLog<String>()
        let panel: ColorVaultsGuideView = ColorVaultsGuideView()
        panel.announcer = { (text: String) in announced.record(text) }
        panel.frame = Self.guideFrame
        panel.layoutIfNeeded()
        let lit: ColorVaultsLitDrawing = try ColorVaultsLitDrawing(level: level, setting: core.play.setting,
                                                                   look: look, palette: palette, variety: variety,
                                                                   reduceFlashing: false)
        lit.setBeat(Self.beat)
        self.driver = CoreDriver<ColorVaultsExperienceCore>(core: core, tick: core.play.tick ?? 0)
        self.view = inputView
        self.guide = panel
        self.outputs = log
        self.announcements = announced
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

    /// The gate number of `id` "g<k>" (k from 1, decimal, no sign, no leading zero), or −1 for any other id.
    static func gateNumber(_ id: String) -> Int {
        guard id.hasPrefix("g"), let number = Int(id.dropFirst()), number >= 1, "g\(number)" == id else { return -1 }
        return number
    }

    /// The engine's action for a play action of the input view, at its own tick: a turn is `vault.turn [gate,
    /// direction]`, the others the shared `play.*` controls. An id that is not "g<k>" goes out as gate −1, which the
    /// engine refuses before the core.
    static func experienceAction(_ move: ColorVaultsAction) -> ExperienceAction {
        switch move {
        case .turn(let gate, let direction, let tick):
            return ExperienceAction(control: "vault.turn", values: [Double(gateNumber(gate)), Double(direction)],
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

    // The shared presenter defaults (`PuzzleSessionTestHosting`) drain the outputs, apply the play actions, send the
    // other controls and take the checkpoints; the members below are the game's part.

    /// Every output the input view has sent, in order (`PuzzleSessionTestHosting`).
    var recordedOutputs: [VaultInteractionOutput] { outputs.outputs }

    /// The play actions of `output`, in order (`PuzzleSessionTestHosting`).
    func moves(of output: VaultInteractionOutput) -> [ColorVaultsAction] {
        output.actions
    }

    /// Presents the feedback of `output` (`PuzzleSessionTestHosting`).
    func presentFeedback(of output: VaultInteractionOutput) {
        present(output.feedback)
    }

    /// Sends `action` to the driven core (`PuzzleSessionTestHosting`).
    func applyToCore(_ action: ExperienceAction) -> ActionResult {
        driver.core.apply(action)
    }

    /// Moves the driver's tick up to the accepted action's (`PuzzleSessionTestHosting`).
    func advanceTick(after move: ColorVaultsAction) {
        driver.tick = max(driver.tick, move.tick)
    }

    /// The core refused without a change, so the same play refuses the same action with the typed reason, which
    /// `ColorVaultsInteraction.rejected(_:action:play:)` turns into feedback (`PuzzleSessionTestHosting`).
    func reportRefusal(of move: ColorVaultsAction) {
        var probe: ColorVaultsPlay = core.play
        if case .failure(let rejection) = probe.apply(move), let interaction = view.interaction {
            present(interaction.rejected(rejection, action: move, play: core.play))
        }
    }

    /// Sends a control that is not a play action (level, watching, settings) at the driver's next tick
    /// (`PuzzleSessionTestHosting`).
    func sendControl(_ control: String, _ values: [Double]) -> ActionResult {
        driver.act(control, values)
    }

    /// Shows a refusal text (for example a locked level's) on the status line, which announces it.
    func showRefusal(_ text: String) {
        refusalText = text
        showGuide()
    }

    /// The name of `cue` as the session records it: its raw value ("shakeGate", "lockGate", "flashBudget" or "none").
    static func cueName(_ cue: ActionRejected.Cue) -> String {
        cue.rawValue
    }

    /// Records the cues and takes the announcement of `feedback` as the spoken text.
    func present(_ feedback: [VaultFeedback]) {
        for item in feedback {
            switch item {
            case .cue(let cue):
                cues.append(Self.cueName(cue))
            case .announce(let text):
                refusalText = text
            }
        }
    }

    /// The tutorial events of R03-G16-07: an accepted turn (`VaultTutorial.event(for:)`) completes step `turn`, a solve
    /// of cv-001 completes step `check`. Other actions complete nothing.
    func advanceTutorial(after move: ColorVaultsAction) {
        if VaultTutorial.event(for: move) == .moved {
            if tutorialStep == 0 { tutorialStep = 1 }
        } else if case .commit = move, tutorialStep == 1, core.levelID == ColorVaultsSessionTests.levelID,
                  core.play.outcome == .solved {
            tutorialStep = 2
        }
    }

    /// Hands the view the snapshot of the previewed or played setting, the play and the next tick, and refreshes the
    /// panel.
    func sync() throws {
        let play: ColorVaultsPlay = core.play
        let setting: VaultSetting = view.interaction?.previewSetting(play) ?? play.setting
        let snapshot: VaultSceneSnapshot = try ColorVaultsSceneCompiler.compile(play.level, setting: setting,
                                                                                tier: Self.tier)
        view.update(level: play.level, snapshot: snapshot, play: play, tick: driver.tick + 1)
        showGuide()
    }

    /// Shows the spoken, watching or status sentence over the tutorial instruction once the panel is presented.
    func showGuide() {
        guard guideStarted else { return }
        let enabled: Bool = core.settings.tutorial
        let instruction: String? = VaultTutorial.instruction(progress: VaultTutorial.restore(step: tutorialStep),
                                                             levelID: core.levelID, enabled: enabled)
        let card: String? = VaultTutorial.ideaCard(levelID: core.levelID, progress: core.progress, enabled: enabled)
        let status: String? = VaultGuideFeedback.sentence(for: core.play)
        let feedback: String? = refusalText ?? core.watchText ?? status
        guide.show(instruction: instruction, card: card, feedback: feedback)
    }

    // MARK: Checkpoint values

    /// The state digest of the core as the engine computes it (builder domain the experience id).
    func coreDigest() throws -> String {
        try driver.digest(domain: ColorVaultsSessionTests.experienceID)
    }

    /// The SHA-256 hex of the RGBA bytes of the 128 × 128 lit frame of what the player sees now: the watched setting
    /// while watching, else the previewed or played setting with the selection highlighted.
    func frameDigest(_ label: String) throws -> String {
        let setting: VaultSetting
        var selection: VaultSelection?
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
        #expect(drawing.look.tier == Self.tier, "\(label): look tier \(drawing.look.tier)")
        #expect(drawing.sceneReason == nil, "\(label): \(drawing.sceneReason ?? "")")
        #expect(drawing.fallbackReason == nil, "\(label): \(drawing.fallbackReason ?? "")")
        #expect(drawing.codeReason == nil, "\(label): \(drawing.codeReason ?? "")")
        #expect(renderHost.lastError == nil, "\(label): \(String(describing: renderHost.lastError))")
        #expect(image.width == Self.frameSize && image.height == Self.frameSize, "\(label): frame size")
        return StableHash.sha256Hex(image.rgba)
    }

    /// The status label's text and every object element's label and value, in the view's element order.
    func accessibilityValue() -> String {
        SceneAccessibilitySummary.text(status: guide.label, elements: view.objectElements)
    }

    /// Destroys the render host and checks that no GPU object leaked and no lit part is left.
    func finish(_ label: String) {
        let host: RenderHost = renderHost
        #expect(host.destroyCountingLeaks() == 0, "\(label): leaked GPU objects")
        #expect(drawing.gpuParts == 0, "\(label): \(drawing.gpuParts) lit parts left")
    }
}

@Suite(.serialized) @MainActor struct ColorVaultsSessionTests {
    /// The experience id the engine uses as the digest builder's domain.
    static let experienceID: String = "r03-g16.color-vaults"
    /// The seed of the session (the game is seed-independent; the catalog is bundled).
    static let seed: UInt64 = 0
    /// The session's level.
    static let levelID: String = "cv-001"
    /// The locked level opened at the stale checkpoint, and its id.
    static let lockedNumber: Int = 2
    static let lockedID: String = "cv-002"
    /// The turned gate (cv-001's one gate) and its id.
    static let gate: Int = 1
    static let gateID: String = "g1"
    /// The accessibility element of gate 1 (200 + k): 201.
    static let gateElementID: Int = 201
    /// The 12 checkpoints, in order.
    static let names: [String] = ["fresh", "tutorial", "stale", "drag", "voiceover", "check", "undo", "solve",
                                  "save", "restore", "watch-start", "watch-end"]
    /// The timestamp of the sweep's touch-down, seconds on the event clock.
    static let dragStart: Double = 10
    /// The step of gate 1 after the drag of −1 from step 0 (the ring of 12 wraps).
    static let dragStep: Int = 11
    /// The actions of the kept solution: three turns and the check.
    static let keptActions: Int = 4
    /// The panel's sentence of the failed check at step 0.
    static let failureText: String = "Chamber 1 shows hue 3 (triangle, one mark), wants hue 6 (square, one mark). "
        + "The outer vault and chamber 1 also clash."
    /// The panel's sentence of the solve.
    static let solvedText: String = "Every marked chamber is right: the vault opens."
    /// The source fixture written with `VC_WRITE_GOLDENS=1`.
    static let fixtureSource: URL = RegressionFixtures.sourceURL(testFile: #filePath,
                                                                  name: RegressionFixtures.sessionTranscriptName)
    /// The tail of the shared script with Polar Waveglass's transcript parameters (the written path, no failure after
    /// writing, a missing fixture recorded and thrown); level 1 watched, at most 80 steps.
    static let tail: PuzzleSessionTail = PuzzleSessionTail(names: names, fixture: fixtureSource, writtenName: .path,
                                                           failAfterWriting: false,
                                                           loadFailure: .recordMissingAndThrow)

    // MARK: - Helpers

    /// The step of gate 1 in the play of `host`, or −1 when the setting has no such gate.
    static func step(_ host: ColorVaultsSessionHost) -> Int {
        let shifts: [Int] = host.core.play.setting.shifts
        return gate < shifts.count ? shifts[gate] : -1
    }

    /// Checks the row (step, moves, outcome) of the data model's table at checkpoint `name`.
    static func expectState(_ host: ColorVaultsSessionHost, _ name: String, step: Int, moves: Int,
                            outcome: ColorVaultsPlay.Outcome) {
        let play: ColorVaultsPlay = host.core.play
        #expect(Self.step(host) == step, "\(name): gate 1 is at step \(Self.step(host)), not \(step)")
        #expect(play.moves == moves, "\(name): \(play.moves) moves, not \(moves)")
        #expect(play.outcome == outcome, "\(name): the outcome is \(play.outcome)")
    }

    /// How many undo steps (`redo` false) or redo steps the play of `host` has, counted on a copy; at most 64.
    static func historySteps(_ host: ColorVaultsSessionHost, redo: Bool) -> Int {
        var play: ColorVaultsPlay = host.core.play
        var steps: Int = 0
        while steps < 64 {
            let tick: Int = (play.tick ?? 0) + 1
            guard case .success = play.apply(redo ? .redo(tick: tick) : .undo(tick: tick)) else { break }
            steps += 1
        }
        return steps
    }

    /// Checks the undo and redo steps at checkpoint `name`.
    static func expectHistory(_ host: ColorVaultsSessionHost, _ name: String, undo: Int, redo: Int) {
        let undoSteps: Int = historySteps(host, redo: false)
        let redoSteps: Int = historySteps(host, redo: true)
        #expect(undoSteps == undo, "\(name): \(undoSteps) undo steps, not \(undo)")
        #expect(redoSteps == redo, "\(name): \(redoSteps) redo steps, not \(redo)")
    }

    /// Checks that `actions` is one turn of gate 1 in `direction`.
    static func expectOneTurn(_ actions: [ColorVaultsAction], direction: Int, _ name: String) {
        var turned: Bool = false
        if actions.count == 1, case .turn(let id, let sense, _) = actions[0] {
            turned = id == gateID && sense == direction
        }
        #expect(turned, "\(name): the input sent \(actions)")
    }

    /// The accessibility value of gate 1's element in the view of `host`.
    static func gateReading(_ host: ColorVaultsSessionHost) -> String {
        SceneAccessibilityProbe.elements(of: host.view)[gateElementID]?.accessibilityValue ?? ""
    }

    /// Selects gate 1 with Tab: at least one press, because the gate is still selected from the drag (from the only
    /// gate Tab wraps to it again), and at most one per chamber, so a gate Tab never reaches stops the loop.
    static func selectGate(on host: ColorVaultsSessionHost) throws {
        let wanted: VaultSelection = .gate(gate)
        let limit: Int = host.core.play.level.chamberCount
        var presses: Int = 0
        repeat {
            host.view.perform(.nextGate)
            presses += 1
        } while host.view.interaction?.selection != wanted && presses < limit
        try host.drain()
        #expect(host.view.interaction?.selection == wanted, "gate 1 is not selectable with Tab")
    }

    // MARK: - T-R03G1609-021 (FR-009; SC-005)

    @Test func sessionMatchesThePinnedTranscript() async throws {
        let curriculum: ColorVaultsCurriculum = try ColorVaultsCurriculum.load()
        let entry: VaultCurriculumEntry = try ColorVaultsLitStillTests.entry(Self.levelID, in: curriculum)
        let level: ColorVaultsLevel = entry.level
        let palette: VaultPalette = ColorVaultsLitStillTests.palette(entry)
        let variety: VaultVariety = ColorVaultsLitStillTests.variety(entry)
        let record: (String) -> Void = { (text: String) -> Void in Issue.record(Comment(rawValue: text)) }
        let failed: ColorVaultsPlay.Outcome = .failedCommit(.unmatched(astray: [1], leaks: [], clashes: [[0, 1]]))
        var session: [SessionCheckpoint] = []

        // 1. fresh: the prepared core and the composed host; the panel is not presented yet.
        let prepared: ColorVaultsExperienceCore = try await ColorVaultsExperienceCore.prepare(seed: Self.seed)
        var host: ColorVaultsSessionHost = try ColorVaultsSessionHost(core: prepared, palette: palette,
                                                                      variety: variety, guideStarted: false)
        #expect(host.core.levelID == Self.levelID, "the session opens \(host.core.levelID)")
        #expect(host.core.play.level == level, "fresh: the core plays the curriculum's level")
        #expect(level.source == 3 && level.targets == [-1, 6] && level.pinned.isEmpty && level.budget == 7,
                "fresh: cv-001 is source \(level.source), targets \(level.targets), budget \(level.budget)")
        #expect(entry.turns.count == 3 && entry.target.shifts == [0, 3], "fresh: witness \(entry.turns)")
        for turn in entry.turns {
            #expect(turn.control == Self.gate && turn.direction == 1, "fresh: witness turn \(turn)")
        }
        Self.expectState(host, "fresh", step: 0, moves: 0, outcome: .open)
        Self.expectHistory(host, "fresh", undo: 0, redo: 0)
        #expect(host.core.keptSolution(level: Self.levelID) == nil, "fresh: nothing is kept")
        #expect(host.shownText == nil && host.announcements.outputs.isEmpty, "fresh: the panel is empty")
        #expect(Self.gateReading(host).contains("pointer on hue 3 "), "fresh: gate 1 reads \(Self.gateReading(host))")
        session.append(try host.checkpoint("fresh"))

        // 2. tutorial: the panel shows and announces the step `turn`.
        host.guideStarted = true
        host.showGuide()
        let turnText: String = VaultTutorial.text(stepID: "turn")
        let checkText: String = VaultTutorial.text(stepID: "check")
        #expect(!turnText.isEmpty && !checkText.isEmpty && turnText != checkText, "tutorial: the step texts")
        #expect(host.shownText == turnText, "tutorial: \(host.shownText ?? "nil")")
        #expect(host.lastAnnouncement == turnText, "tutorial: the instruction is announced")
        Self.expectState(host, "tutorial", step: 0, moves: 0, outcome: .open)
        session.append(try host.checkpoint("tutorial"))

        // 3. stale (shared): a turn at tick −1 is refused with its cue only; the locked level 2 is refused and its text
        // shown and announced; digest and save are unchanged after each.
        let staleMove: ColorVaultsAction = .turn(gate: Self.gateID, direction: 1, tick: -1)
        let cuesBefore: Int = host.cues.count
        let announcedBefore: Int = host.announcements.outputs.count
        let staleHost: ColorVaultsSessionHost = host
        session.append(try PuzzleSessionScript.staleAndLocked(
            host: staleHost, name: "stale", lockedNumber: Self.lockedNumber,
            stale: { () throws -> ActionResult in
                let result: ActionResult = staleHost.apply(staleMove)
                try staleHost.drain()
                return result
            },
            afterStale: { () -> [String] in
                var problems: [String] = PuzzleSessionScript.staleProblems(
                    name: "stale", cues: staleHost.cues, cuesBefore: cuesBefore,
                    cue: ColorVaultsSessionHost.cueName(.none), shownText: staleHost.shownText, wantedText: turnText)
                if staleHost.announcements.outputs.count != announcedBefore {
                    problems.append("stale: the stale turn was announced")
                }
                return problems
            },
            record: record))
        Self.expectState(host, "stale", step: 0, moves: 0, outcome: .open)
        Self.expectHistory(host, "stale", undo: 0, redo: 0)
        #expect(host.lastCode == PuzzleSessionScript.ruleCode("r03-g16.locked"), "stale: \(host.lastCode)")

        // 4. drag: a touch sweep of gate 1 by −1: pending with its preview before release, one turn on release.
        let interaction: ColorVaultsInteraction = try #require(host.view.interaction)
        let shown: ColorVaultsInputTests.Fixture = try ColorVaultsInputTests.fixture(Self.levelID)
        #expect(shown.play.setting == host.core.play.setting, "drag: the sweep is made for the shown setting")
        let events: [PointerEvent] = try #require(
            ColorVaultsInputTests.sweep(Self.gate, direction: -1, shown, camera: interaction.camera,
                                        t0: Self.dragStart, release: true),
            "drag: a usable view point on gate 1")
        try #require(events.count == ColorVaultsInputTests.dragMoves + 2, "drag: \(events.count) events")
        #expect(events[0].timestamp == Self.dragStart, "drag: the first event is at \(events[0].timestamp) s")
        let outputsBeforeDrag: Int = host.outputs.outputs.count
        for index in 0..<(events.count - 1) { host.view.send(events[index]) }
        let pending: VaultPendingTurn? = host.view.interaction?.pending
        #expect(pending == VaultPendingTurn(gate: Self.gate, count: -1),
                "drag: pending \(String(describing: pending))")
        let preview: VaultSetting? = host.view.interaction?.previewSetting(host.core.play)
        #expect(preview?.shifts == [0, Self.dragStep], "drag: the preview is \(String(describing: preview))")
        #expect(host.moves(fromOutput: outputsBeforeDrag).isEmpty, "drag: nothing is sent before the release")
        host.view.send(events[events.count - 1])
        Self.expectOneTurn(host.moves(fromOutput: outputsBeforeDrag), direction: -1, "drag")
        try host.drain()
        #expect(host.lastCode == "accepted", "drag: \(host.lastCode)")
        #expect(host.view.interaction?.pending == nil, "drag: nothing is pending after the release")
        Self.expectState(host, "drag", step: Self.dragStep, moves: 1, outcome: .open)
        Self.expectHistory(host, "drag", undo: 1, redo: 0)
        #expect(host.shownText == checkText, "drag: the tutorial shows \(host.shownText ?? "nil")")
        #expect(Self.gateReading(host).contains("pointer on hue 2 "), "drag: gate 1 reads \(Self.gateReading(host))")
        session.append(try host.checkpoint("drag"))

        // 5. voiceover: the increment of element 201 turns gate 1 back to step 0; it spends a second move.
        let element: UIAccessibilityElement = try #require(
            SceneAccessibilityProbe.elements(of: host.view)[Self.gateElementID], "voiceover: element 201")
        #expect(element.accessibilityTraits.contains(.adjustable), "voiceover: gate 1 is adjustable")
        let outputsBeforeVoiceOver: Int = host.outputs.outputs.count
        element.accessibilityIncrement()
        Self.expectOneTurn(host.moves(fromOutput: outputsBeforeVoiceOver), direction: 1, "voiceover")
        try host.drain()
        #expect(host.lastCode == "accepted", "voiceover: \(host.lastCode)")
        Self.expectState(host, "voiceover", step: 0, moves: 2, outcome: .open)
        Self.expectHistory(host, "voiceover", undo: 2, redo: 0)
        #expect(host.shownText == checkText, "voiceover: the tutorial shows \(host.shownText ?? "nil")")
        session.append(try host.checkpoint("voiceover"))

        // 6. check: Space at step 0 fails; the panel names the astray chamber and the clash, and announces it.
        host.view.perform(.check)
        try host.drain()
        #expect(host.lastCode == "accepted", "check: \(host.lastCode)")
        Self.expectState(host, "check", step: 0, moves: 2, outcome: failed)
        Self.expectHistory(host, "check", undo: 2, redo: 0)
        #expect(host.shownText == Self.failureText, "check: the status shows \(host.shownText ?? "nil")")
        #expect(host.lastAnnouncement == Self.failureText, "check: the failure is announced")
        session.append(try host.checkpoint("check"))

        // 7. undo: ⌘Z goes back over the VoiceOver turn, because a check adds no undo step; the sentence is gone.
        host.view.perform(.undo)
        try host.drain()
        #expect(host.lastCode == "accepted", "undo: \(host.lastCode)")
        Self.expectState(host, "undo", step: Self.dragStep, moves: 1, outcome: .open)
        Self.expectHistory(host, "undo", undo: 1, redo: 1)
        #expect(host.shownText == checkText, "undo: the status shows \(host.shownText ?? "nil")")
        session.append(try host.checkpoint("undo"))

        // 8. solve: ⌘R, Tab to gate 1, → three times (the witness), Space: solved, kept, level 2 opens.
        host.view.perform(.restart)
        try host.drain()
        #expect(host.lastCode == "accepted", "solve: restart \(host.lastCode)")
        Self.expectState(host, "solve after the restart", step: 0, moves: 0, outcome: .open)
        try Self.selectGate(on: host)
        for number in 1...entry.turns.count {
            let outputsBeforeTurn: Int = host.outputs.outputs.count
            host.view.perform(.turn(direction: 1))
            Self.expectOneTurn(host.moves(fromOutput: outputsBeforeTurn), direction: 1, "solve turn \(number)")
            try host.drain()
            #expect(host.lastCode == "accepted", "solve turn \(number): \(host.lastCode)")
        }
        host.view.perform(.check)
        try host.drain()
        #expect(host.lastCode == "accepted", "solve: \(host.lastCode)")
        Self.expectState(host, "solve", step: 3, moves: 3, outcome: .solved)
        #expect(host.core.play.setting == entry.target, "solve: \(host.core.play.setting)")
        #expect(host.core.progress.solved.contains(Self.levelID), "solve: the solve is recorded")
        let kept: KeptSolution<ColorVaultsAction>? = host.core.keptSolution(level: Self.levelID)
        #expect(kept?.actions.count == Self.keptActions && kept?.moves == 3,
                "solve: kept \(String(describing: kept))")
        var levelTwoOpens: Bool = false
        if case .success = host.core.progress.open(Self.lockedID) { levelTwoOpens = true }
        #expect(levelTwoOpens, "solve: level 2 is still locked")
        #expect(host.core.outcome?.code == PuzzleCoreParts.solvedCode, "solve: the core's outcome")
        #expect(host.shownText == Self.solvedText, "solve: the status shows \(host.shownText ?? "nil")")
        session.append(try host.checkpoint("solve"))

        // 9 … 12 and the transcript (shared): save, restore into a new core and host, watch-start, watch-end; the 12
        // names checked and the transcript compared (or written with VC_WRITE_GOLDENS=1).
        try PuzzleSessionScript.saveRestoreWatch(
            host: &host, session: &session, seed: Self.seed, watchCount: kept?.actions.count, tail: Self.tail,
            makeHost: { (core: ColorVaultsExperienceCore) throws -> ColorVaultsSessionHost in
                let restored: ColorVaultsSessionHost = try ColorVaultsSessionHost(
                    core: core, palette: palette, variety: variety, guideStarted: true)
                Self.expectState(restored, "restore", step: 3, moves: 3, outcome: .solved)
                #expect(restored.shownText == Self.solvedText, "restore: \(restored.shownText ?? "nil")")
                return restored
            },
            sameShown: { (watched: VaultPlayState, saved: VaultPlayState) -> Bool in
                watched.setting == saved.setting && watched.setting == entry.target
            },
            pinned: { () throws -> SessionTranscript in
                try RegressionFixtures.pinnedTranscript(bundle: Bundle.module)
            },
            record: record)
        #expect(host.core.watchPosition == nil && host.core.levelID == Self.levelID, "the restored host ends idle")
        Self.expectState(host, "after watching", step: 3, moves: 3, outcome: .solved)
    }
}
#endif
