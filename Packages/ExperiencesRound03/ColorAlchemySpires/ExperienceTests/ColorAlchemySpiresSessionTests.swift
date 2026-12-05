// ColorAlchemySpiresSessionTests — feature R03-G05-09 T-R03G0509-021 (agent E) (FR-R03G0509-007; SC-R03G0509-004;
// US3; spec clarification 3; research D6; data-model.md §Session transcript). One scripted session on one simulator
// host joins the input view (`ColorAlchemySpiresInputView`, 844 × 390 points, the input tests' viewport), the
// experience core (`ColorAlchemySpiresExperienceCore`, seed 0, cas-001, driven by the shared `CoreDriver`), the guide
// panel (`ColorAlchemySpiresGuideView`, the status line) and the lit drawing (`ColorAlchemySpiresLitDrawing`, tier 0,
// beat 0, the interaction's camera) and runs 12 checkpoints in this order, Harmonic Archipelago's session of
// R03-G04-09 in Spires' terms:
//   fresh, tutorial, stale, carry, voiceover, check, undo, solve, save, restore, watch-start, watch-end.
// The host plays the presenter's part (no presenter before X-R03-G05): every output of the input view is drained in
// order, its feedback is presented (cues recorded, an announcement taken as the status text) and its actions are
// applied to the core as `ExperienceAction`s (`spire.place`, `spire.lift`, `play.undo`, `play.redo`, `play.restart`,
// `play.commit`); a refusal of the rules is turned into feedback with `ColorAlchemySpiresInteraction.rejected(_:action:
// state:)` (cue, then the announcement when the reason has one), and the view is updated with the snapshot of the
// preview or play stacks, the play state and the next tick (the driver's tick + 1). Other controls (`level.open`,
// `watch.*`) go through `CoreDriver.act`. The status line shows, by priority, the last spoken text (a refusal or a
// reading), the watching text ("Step p of n") or `SpireGuideFeedback.sentence(for:level:stacks:)` of the play status,
// over the tutorial instruction (`SpireTutorial.instruction`) once the panel has been presented (cas-001 has no idea
// card). Clues follow the standard settings resolved against the fixed standard system flags
// (`GuideSystemFlags.standard`), never the simulator's own accessibility settings, so the frame is reproducible.
// Script (cas-001's witness is one place of kind 1 on row 1 column 2, budget 5; its heights are 1, so only the two
// empty plinths take a disc):
//   - stale (shared `PuzzleSessionScript.staleAndLocked`): the witness place at tick lastTick − 1 is refused
//     `r03-g05.staleTick` silently by design (cue `none`, no text, R03-G05-06 research D11), then the locked cas-002
//     is refused `r03-g05.locked` with its text shown and announced; both leave the digest and the save unchanged;
//   - carry: a touch carry through the view's internal `send(_:)` from tray slot 0 to the first other plinth that
//     takes kind 1 (not the witness cell): its preview before release, one `.place` on release;
//   - voiceover: the "Lift top disc" custom action of that plinth's element: one `.lift`, the board back at its start;
//   - check: Check (Space) commits the start board, which does not solve; moves remain, so the play is blocked and the
//     status line names its first failure (the judge's reason);
//   - undo: ⌘Z undoes the commit; the play is playing again with the same stacks and moves;
//   - solve: Tab to the witness plinth, the digit of its kind and Return (the witness place), then Check: cas-001 is
//     solved and its solution kept;
//   - save, restore, watch-start, watch-end and the transcript tail: the shared `PuzzleSessionScript.saveRestoreWatch`.
// At each checkpoint the session records, with the shared `SessionCheckpoint` (VisualCoreTestSupport):
//   - core: the state digest hex (`CoreDriver.digest(domain:)` with the experience id "r03-g05.color-alchemy-spires"
//     as builder domain, as `ColorAlchemySpiresSaveTests` computes it; the core writes its own domain
//     "r03-g05.color-alchemy-spires.v2" first);
//   - frame: the SHA-256 hex of the RGBA bytes of a 128 × 128 lit frame of what the player sees (the preview or play
//     stacks with the selection and the armed kind highlighted at `highlightGain`, or the watched stacks while
//     watching);
//   - accessibility: "status: <the status label's text>" and, per cell element of the input view (ids below the cell
//     count), " | <label>: <accessibility value>" (Archipelago's form, so the board's readings are pinned too).
// Each checkpoint prints `SessionCheckpoint.probe(code:)` with the host's last result code. The checkpoints are
// compared with `Fixtures/session-transcript.json` by the shared `SessionTranscript.checkOrWrite` with Harmonic
// Archipelago's parameters (the written path, no failure after writing, a missing fixture recorded and thrown); with
// `VC_WRITE_GOLDENS=1` the transcript is written to the source fixture instead. Every refusal leaves the digest
// unchanged; every refusal with a text is shown and announced. Every host is destroyed with no leaked GPU object and
// no lit part left. No clock, no random source, no wall-clock assertion. Explicit types, plain loops.
#if os(iOS)
import ColorAlchemySpiresCore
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
@testable import ColorAlchemySpiresExperience
@testable import ColorAlchemySpiresScene

/// The input view, the experience core, the guide panel and the lit drawing of one session (test only). The host
/// does what the presenter will do: drain the view's outputs, apply their actions to the core, report refusals and
/// update the view, the status line and the drawing. It hands itself to the shared session script
/// (`PuzzleSessionHosting`).
@MainActor final class ColorAlchemySpiresSessionHost: PuzzleSessionHosting {
    /// The viewport of the input view, points (landscape, `ColorAlchemySpiresInputTests.viewport`).
    static let viewFrame: CGRect = CGRect(x: 0, y: 0, width: 844, height: 390)
    /// The guide panel's frame, points.
    static let guideFrame: CGRect = CGRect(x: 0, y: 0, width: 390, height: 240)
    /// The frame edge in pixels (clarification 3).
    static let frameSize: Int = 128
    /// The beat of every drawn frame (clarification 3).
    static let beat: Int = 0
    /// The quality tier of every drawn frame (the richest look).
    static let tier: Int = 0
    /// The identifier prefix of the input view's object elements.
    static let elementPrefix: String = "scene-object-"

    /// The core and the tick of its last action (the shared driver).
    private(set) var driver: CoreDriver<ColorAlchemySpiresExperienceCore>
    let view: ColorAlchemySpiresInputView
    let guide: ColorAlchemySpiresGuideView
    let outputs: SpireOutputLog
    let guideLog: SpiresGuideLog
    let drawing: ColorAlchemySpiresLitDrawing
    let renderHost: RenderHost
    /// The guide settings resolved against the fixed standard system flags.
    let comfort: GuideComfort
    /// The tutorial step shown (0 place, 1 check, 2 lift, 3 free), from the core's progress and the accepted events.
    private(set) var tutorialStep: Int
    /// Whether the tutorial and status panel has been presented.
    var guideStarted: Bool
    /// The last spoken text of the input (a refusal or a reading), shown until the next accepted action.
    private(set) var spokenText: String?
    /// The cues of every feedback, "<cue>@<cell or -1>/<kind or -1>", in order.
    private(set) var cues: [String] = []
    /// The result code of the last action applied.
    private(set) var lastCode: String = "accepted"
    /// The outputs of `outputs` already drained.
    private var drained: Int = 0

    /// The driven core.
    var core: ColorAlchemySpiresExperienceCore { driver.core }
    /// The text the status line shows now.
    var shownText: String? { guide.shownText }
    /// The last text the guide panel announced.
    var lastAnnouncement: String? { guideLog.announcements.last }
    /// Whether the input view has a selection.
    var hasSelection: Bool { view.interaction?.selection != nil }

    /// A host over `core` at its play: the play's stacks frame the interaction and the drawing.
    init(core: ColorAlchemySpiresExperienceCore, guideStarted: Bool) throws {
        let level: ColorAlchemySpiresLevel = core.play.level
        let tier0: SpireLook = try SpireLookTable.standard.look(tier: Self.tier)
        let log: SpireOutputLog = SpireOutputLog()
        let inputView: ColorAlchemySpiresInputView = ColorAlchemySpiresInputView()
        inputView.frame = Self.viewFrame
        inputView.layoutIfNeeded()
        inputView.onOutput = { (output: SpireInteractionOutput) in
            log.record(output)
        }
        let announced: SpiresGuideLog = SpiresGuideLog()
        let panel: ColorAlchemySpiresGuideView = ColorAlchemySpiresGuideView()
        panel.announcer = { (text: String) in announced.announcements.append(text) }
        panel.frame = Self.guideFrame
        panel.layoutIfNeeded()
        let lit: ColorAlchemySpiresLitDrawing = ColorAlchemySpiresLitDrawing(level: level,
                                                                             stacks: core.playState.stacks,
                                                                             look: tier0, reduceFlashing: false)
        lit.setBeat(Self.beat)
        self.driver = CoreDriver<ColorAlchemySpiresExperienceCore>(core: core, tick: core.playState.lastTick)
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

    /// The engine's action for a play action of the input view.
    static func experienceAction(_ move: ColorAlchemySpiresAction) -> ExperienceAction {
        switch move {
        case .place(let cell, let kind, let tick):
            return ExperienceAction(control: "spire.place", values: [Double(cell), Double(kind)], step: tick)
        case .lift(let cell, let tick):
            return ExperienceAction(control: "spire.lift", values: [Double(cell)], step: tick)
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

    /// Delivers every output of the input view not yet drained, in order (its feedback first, then its actions),
    /// then updates the view and the panel.
    func drain() throws {
        while drained < outputs.outputs.count {
            let output: SpireInteractionOutput = outputs.outputs[drained]
            drained += 1
            present(output.feedback)
            for move in output.actions { _ = apply(move) }
        }
        try sync()
    }

    /// Applies one play action to the core at its own tick. An accepted action clears the spoken text, advances the
    /// tutorial and moves the driver's tick up to the action's; a refusal of the play's rules is reported through
    /// `ColorAlchemySpiresInteraction.rejected(_:action:state:)`.
    @discardableResult
    func apply(_ move: ColorAlchemySpiresAction) -> ActionResult {
        let result: ActionResult = driver.core.apply(Self.experienceAction(move))
        lastCode = result.code
        if result.isAccepted {
            spokenText = nil
            advanceTutorial(after: move)
            driver.tick = max(driver.tick, move.tick)
            return result
        }
        // The core refused without a change, so the same play refuses the same action with the typed reason.
        var probe: ColorAlchemySpiresPlay = core.play
        if case .failure(let rejected) = probe.apply(move), let interaction = view.interaction {
            present(interaction.rejected(rejected, action: move, state: core.playState).feedback)
        }
        return result
    }

    /// Applies a control that is not a play action (level, watching, settings) at the driver's next tick, then
    /// updates.
    @discardableResult
    func act(_ control: String, _ values: [Double] = []) throws -> ActionResult {
        let result: ActionResult = driver.act(control, values)
        lastCode = result.code
        if result.isAccepted { spokenText = nil }
        try sync()
        return result
    }

    /// Shows a refusal text (for example a locked level's) on the status line, which announces it.
    func showRefusal(_ text: String) {
        spokenText = text
        showGuide()
    }

    /// Records the cues and takes the announcement of `feedback` as the spoken text.
    func present(_ feedback: [SpireFeedback]) {
        for item in feedback {
            switch item {
            case .cue(let cue, cell: let cell, kind: let kind):
                cues.append("\(cue.rawValue)@\(cell ?? -1)/\(kind ?? -1)")
            case .announce(let text):
                spokenText = text
            }
        }
    }

    /// The tutorial events of R03-G05-07 (`SpireTutorial.event(for:)`): an accepted place or lift completes step
    /// `place`; a solve of cas-001 completes step `check`. Other actions complete nothing.
    func advanceTutorial(after move: ColorAlchemySpiresAction) {
        switch move {
        case .place, .lift:
            if tutorialStep == 0 { tutorialStep = 1 }
        case .commit:
            if tutorialStep == 1, core.levelID == "cas-001", core.playState.status == .solved { tutorialStep = 2 }
        case .undo, .redo, .restart:
            break
        }
    }

    /// Hands the view the snapshot of the preview or play stacks, the play state and the next tick, and refreshes
    /// the panel.
    func sync() throws {
        let state: ColorAlchemySpiresState = core.playState
        let level: ColorAlchemySpiresLevel = core.play.level
        let stacks: SpireStacks = view.interaction?.previewStacks(state) ?? state.stacks
        let snapshot: SpireSceneSnapshot = try ColorAlchemySpiresSceneCompiler.compile(level, stacks: stacks,
                                                                                       tier: Self.tier)
        view.update(level: level, snapshot: snapshot, state: state, tick: driver.tick + 1)
        showGuide()
    }

    /// Shows the spoken, watching or status sentence over the tutorial instruction once the panel is presented.
    func showGuide() {
        guard guideStarted else { return }
        let enabled: Bool = core.settings.tutorial
        let instruction: String? = SpireTutorial.instruction(
            progress: SpireTutorial.restore(step: tutorialStep), levelID: core.levelID, enabled: enabled)
        let card: String? = SpireTutorial.ideaCard(levelID: core.levelID, progress: core.progress, enabled: enabled)
        let state: ColorAlchemySpiresState = core.playState
        let status: String? = SpireGuideFeedback.sentence(for: state.status, level: core.play.level,
                                                          stacks: state.stacks)
        let feedback: String? = spokenText ?? core.watchText ?? status
        guide.show(instruction: instruction, card: card, feedback: feedback)
    }

    // MARK: Checkpoint values

    /// The state digest of the core as the engine computes it (builder domain the experience id).
    func coreDigest() throws -> String {
        try driver.digest(domain: ColorAlchemySpiresSessionTests.experienceID)
    }

    /// The SHA-256 hex of the RGBA bytes of the 128 × 128 lit frame of what the player sees now.
    func frameDigest(_ label: String) throws -> String {
        let stacks: SpireStacks
        var selection: SpireSelection? = nil
        var armed: Int? = nil
        if let watching = core.watchState {
            stacks = watching.play.state.stacks
        } else {
            stacks = view.interaction?.previewStacks(core.playState) ?? core.playState.stacks
            selection = view.interaction?.selection
            armed = view.interaction?.armed
        }
        drawing.update(stacks: stacks)
        drawing.camera = view.interaction?.camera
        drawing.setHighlight(selection, armed: armed, gain: view.settings.highlightGain)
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
        guard let identifier = element.accessibilityIdentifier, identifier.hasPrefix(elementPrefix) else {
            return nil
        }
        return Int(identifier.dropFirst(elementPrefix.count))
    }

    /// The status label's text (its text; `UILabel.accessibilityLabel` is nil outside VoiceOver) and every cell
    /// element's label and value.
    func accessibilityValue() -> String {
        let label: UILabel = guide.label
        let status: String = label.isHidden ? "" : (label.text ?? "")
        var text: String = "status: \(status)"
        let cells: Int = core.play.level.cells.count
        for element in view.objectElements {
            guard let id = Self.controlID(element), id >= 0, id < cells else { continue }
            text += " | \(element.accessibilityLabel ?? ""): \(element.accessibilityValue ?? "")"
        }
        return text
    }

    /// The checkpoint `name` of the current state; prints its PROBE line.
    func checkpoint(_ name: String) throws -> SessionCheckpoint {
        let checkpoint: SessionCheckpoint = SessionCheckpoint(name: name, core: try coreDigest(),
                                                              frame: try frameDigest(name),
                                                              accessibility: accessibilityValue())
        print(checkpoint.probe(code: lastCode))
        return checkpoint
    }

    /// Destroys the render host and checks that no GPU object leaked and no lit part is left.
    func finish(_ label: String) {
        ColorAlchemySpiresLitStillTests.finish(renderHost, label)
        #expect(drawing.gpuParts == 0, "\(label): \(drawing.gpuParts) lit parts left")
    }
}

@Suite(.serialized) @MainActor struct ColorAlchemySpiresSessionTests {
    /// The experience id the engine uses as the digest builder's domain (`ColorAlchemySpiresSaveTests.experienceID`).
    static let experienceID: String = "r03-g05.color-alchemy-spires"
    /// The seed of the session (the game is seed-independent; the catalog is bundled).
    static let seed: UInt64 = 0
    /// The session's level.
    static let levelID: String = "cas-001"
    /// The locked level opened at the stale checkpoint (catalog number 2).
    static let lockedNumber: Int = 2
    /// The 12 checkpoints of clarification 3, in order.
    static let names: [String] = ["fresh", "tutorial", "stale", "carry", "voiceover", "check", "undo", "solve",
                                  "save", "restore", "watch-start", "watch-end"]
    /// The tray kind of the carry (tray slot 0, "Kind 1").
    static let carryKind: Int = 0
    /// The pointer moves of the carry (`ColorAlchemySpiresInputTests.dragMoves`).
    static let carryMoves: Int = 8
    /// The timestamp of the carry's touch-down, seconds on the event clock.
    static let carryStart: Double = 10
    /// The moves spent before the failing commit (the carry's place and the VoiceOver lift).
    static let movesBeforeCheck: Int = 2
    /// The source fixture written with `VC_WRITE_GOLDENS=1`.
    static let fixtureSource: URL = RegressionFixtures.sourceURL(testFile: #filePath,
                                                                  name: RegressionFixtures.sessionTranscriptName)
    /// The tail of the shared script: Harmonic Archipelago's transcript parameters (the written path, no failure
    /// after writing, a missing fixture recorded and thrown); level 1 watched, at most 80 steps.
    static let tail: PuzzleSessionTail = PuzzleSessionTail(names: names, fixture: fixtureSource, writtenName: .path,
                                                           failAfterWriting: false,
                                                           loadFailure: .recordMissingAndThrow)

    // MARK: - Helpers

    /// The actions of the outputs of `host` from index `start` on, in order.
    static func actions(of host: ColorAlchemySpiresSessionHost, from start: Int) -> [ColorAlchemySpiresAction] {
        var out: [ColorAlchemySpiresAction] = []
        var index: Int = start
        while index < host.outputs.outputs.count {
            out.append(contentsOf: host.outputs.outputs[index].actions)
            index += 1
        }
        return out
    }

    /// The input-test fixture of what `host` shows now: its level and play state, the snapshot at the play stacks
    /// (tier 0) and its pickables, so the input tests' `partPoint` finds view points on it.
    static func shownFixture(_ host: ColorAlchemySpiresSessionHost,
                             entry: SpireCurriculumEntry) throws -> ColorAlchemySpiresInputTests.Fixture {
        let state: ColorAlchemySpiresState = host.core.playState
        let snapshot: SpireSceneSnapshot = try ColorAlchemySpiresSceneCompiler.compile(
            entry.level, stacks: state.stacks, tier: ColorAlchemySpiresSessionHost.tier)
        return ColorAlchemySpiresInputTests.Fixture(entry: entry, level: entry.level, state: state, snapshot: snapshot,
                                                    pickables: ColorAlchemySpiresPicking.pickables(snapshot))
    }

    /// Selects plinth `cell` with Tab (at most one press per cell and one more, so a plinth Tab never reaches stops
    /// the loop).
    static func selectPlinth(_ cell: Int, on host: ColorAlchemySpiresSessionHost) throws {
        var presses: Int = 0
        let limit: Int = host.core.play.level.cells.count + 1
        while host.view.interaction?.selection != .cell(cell) && presses < limit {
            host.view.perform(.nextPlinth)
            presses += 1
        }
        try host.drain()
        #expect(host.view.interaction?.selection == .cell(cell), "plinth \(cell) is not selectable with Tab")
    }

    /// Whether `action` is a place of kind `kind` on `cell`.
    static func isPlace(_ action: ColorAlchemySpiresAction?, cell: Int, kind: Int) -> Bool {
        guard let action, case .place(let placed, let disc, _) = action else { return false }
        return placed == cell && disc == kind
    }

    /// Whether `action` is a lift of `cell`.
    static func isLift(_ action: ColorAlchemySpiresAction?, cell: Int) -> Bool {
        guard let action, case .lift(let lifted, _) = action else { return false }
        return lifted == cell
    }

    /// The problems right after the stale tick: its cue delivered once (`none` with the action's cell and kind) and
    /// the status line still showing `shown` (staleTick has no spoken text).
    static func staleProblems(_ host: ColorAlchemySpiresSessionHost, cuesBefore: Int, cue: String,
                              shown: String) -> [String] {
        var problems: [String] = []
        if !(host.cues.count == cuesBefore + 1 && host.cues.last == cue) {
            problems.append("stale: the refusal's cue was not delivered: \(host.cues)")
        }
        if host.shownText != shown { problems.append("stale: the stale tick shows no text") }
        return problems
    }

    // MARK: - T-R03G0509-021 (FR-007; SC-004)

    @Test func sessionMatchesThePinnedTranscript() async throws {
        let curriculum: SpireCurriculum = try SpireCurriculum.load()
        let entry: SpireCurriculumEntry = try ColorAlchemySpiresLitStillTests.entry(Self.levelID, in: curriculum)
        let level: ColorAlchemySpiresLevel = entry.level
        let record: (String) -> Void = { (text: String) -> Void in Issue.record(Comment(rawValue: text)) }
        var witness: (cell: Int, kind: Int)? = nil
        for move in entry.moves where witness == nil {
            if case .place(let cell, let kind) = move { witness = (cell, kind) }
        }
        let solving: (cell: Int, kind: Int) = try #require(witness, "cas-001's witness places a disc")
        var session: [SessionCheckpoint] = []

        // 1. fresh: the prepared core, the composed host; the tutorial is not presented yet.
        let prepared: ColorAlchemySpiresExperienceCore =
            try await ColorAlchemySpiresExperienceCore.prepare(seed: Self.seed)
        var host: ColorAlchemySpiresSessionHost = try ColorAlchemySpiresSessionHost(core: prepared,
                                                                                    guideStarted: false)
        #expect(host.core.levelID == Self.levelID, "the session opens \(host.core.levelID)")
        #expect(host.core.playState.status == .playing && host.core.playState.movesSpent == 0, "fresh play")
        #expect(host.core.playState.stacks == level.startStacks, "fresh: the start stacks")
        #expect(host.guide.shownText == nil, "fresh: the panel shows nothing yet")
        #expect(entry.moves.count == 1 && level.budget > Self.movesBeforeCheck + 1,
                "fresh: witness \(entry.moves), budget \(level.budget)")
        var cellElements: Int = 0
        for element in host.view.objectElements {
            if let id = ColorAlchemySpiresSessionHost.controlID(element), id >= 0, id < level.cells.count {
                cellElements += 1
            }
        }
        #expect(cellElements == level.cells.count, "fresh: cell elements \(cellElements)")
        session.append(try host.checkpoint("fresh"))

        // 2. tutorial: the panel shows and announces step 1 of the tutorial ("place").
        host.guideStarted = true
        host.showGuide()
        let placeText: String = SpireTutorial.text(stepID: "place")
        #expect(host.guide.shownText == placeText, "tutorial: \(host.guide.shownText ?? "nil")")
        #expect(host.guideLog.announcements.last == placeText, "tutorial: the instruction is announced")
        session.append(try host.checkpoint("tutorial"))

        // 3. stale (shared): the witness place older than the play's last tick is refused with the digest and the
        // save unchanged, as its cue only; the locked cas-002 is then refused and its text shown and announced.
        let staleMove: ColorAlchemySpiresAction = .place(cell: solving.cell, kind: solving.kind,
                                                         tick: host.core.playState.lastTick - 1)
        let cuesBefore: Int = host.cues.count
        let staleCue: String = "\(SpireCue.none.rawValue)@\(solving.cell)/\(solving.kind)"
        let staleHost: ColorAlchemySpiresSessionHost = host
        session.append(try PuzzleSessionScript.staleAndLocked(
            host: staleHost, name: "stale", lockedNumber: Self.lockedNumber,
            stale: { () throws -> ActionResult in
                let result: ActionResult = staleHost.apply(staleMove)
                try staleHost.drain()
                return result
            },
            afterStale: { () -> [String] in
                Self.staleProblems(staleHost, cuesBefore: cuesBefore, cue: staleCue, shown: placeText)
            },
            record: record))

        // 4. carry: a touch carry from tray slot 0 to the first other plinth that takes kind 1, through the view's
        // internal handler as ColorAlchemySpiresInputTests drives it: the preview before release, one place.
        let interaction: ColorAlchemySpiresInteraction = try #require(host.view.interaction)
        let camera: OrbitCamera = interaction.camera
        let shown: ColorAlchemySpiresInputTests.Fixture = try Self.shownFixture(host, entry: entry)
        let slotPoint: Vec2 = try #require(ColorAlchemySpiresInputTests.partPoint(shown, .slot(Self.carryKind),
                                                                                  camera: camera),
                                           "carry: a view point picks tray slot 1")
        var target: (cell: Int, point: Vec2)? = nil
        for cell in 0..<level.cells.count where target == nil && cell != solving.cell && level.isBuildable(cell) {
            guard ColorAlchemySpiresField.apply(.place(cell: cell, kind: Self.carryKind), to: shown.state.stacks,
                                                in: level) != nil,
                  let point = ColorAlchemySpiresInputTests.partPoint(shown, .cell(cell), camera: camera) else {
                continue
            }
            target = (cell, point)
        }
        let carried: (cell: Int, point: Vec2) = try #require(target, "carry: a view point picks another plinth")
        let expectedPreview: SpireStacks? = ColorAlchemySpiresField.apply(
            .place(cell: carried.cell, kind: Self.carryKind), to: shown.state.stacks, in: level)
        let events: [PointerEvent] = ColorAlchemySpiresInputTests.drag(from: slotPoint, to: carried.point,
                                                                       moves: Self.carryMoves, t0: Self.carryStart)
        let outputsBeforeCarry: Int = host.outputs.outputs.count
        var index: Int = 0
        while index < events.count {
            host.view.send(events[index])
            if index == events.count - 2 {
                #expect(host.view.interaction?.previewStacks(host.core.playState) == expectedPreview,
                        "carry: the carry previews the place")
                #expect(host.view.interaction?.carry
                        == SpireCarry(source: .tray(Self.carryKind), hover: .cell(carried.cell)),
                        "carry: carrying kind 1 over plinth \(carried.cell)")
            }
            index += 1
        }
        let carryActions: [ColorAlchemySpiresAction] = Self.actions(of: host, from: outputsBeforeCarry)
        try host.drain()
        #expect(carryActions.count == 1 && Self.isPlace(carryActions.first, cell: carried.cell, kind: Self.carryKind),
                "carry: the carry gave \(carryActions)")
        #expect(host.lastCode == "accepted", "carry: \(host.lastCode)")
        #expect(host.view.interaction?.carry == nil, "carry: the carry ends on release")
        #expect(host.core.playState.stacks == expectedPreview, "carry: stacks \(host.core.playState.stacks)")
        #expect(host.core.playState.movesSpent == 1, "carry: moves \(host.core.playState.movesSpent)")
        #expect(host.guide.shownText == SpireTutorial.text(stepID: "check"), "carry: the tutorial advances")
        session.append(try host.checkpoint("carry"))

        // 5. voiceover: the "Lift top disc" custom action of the carried plinth's element: one accepted lift, the
        // board back at its start stacks.
        #expect(ColorAlchemySpiresInputMap.liftAction == "Lift top disc", "voiceover: the action's name")
        let element: UIAccessibilityElement? = ColorAlchemySpiresInputTests.elements(host.view)[carried.cell]
        #expect(element != nil, "voiceover: element \(carried.cell)")
        let outputsBeforeVoiceOver: Int = host.outputs.outputs.count
        let ran: Bool = ColorAlchemySpiresInputTests.runAction(ColorAlchemySpiresInputMap.liftAction, of: element)
        #expect(ran, "voiceover: plinth \(carried.cell) offers \(ColorAlchemySpiresInputMap.liftAction)")
        let voiceOverActions: [ColorAlchemySpiresAction] = Self.actions(of: host, from: outputsBeforeVoiceOver)
        try host.drain()
        #expect(voiceOverActions.count == 1 && Self.isLift(voiceOverActions.first, cell: carried.cell),
                "voiceover: \(voiceOverActions)")
        #expect(host.lastCode == "accepted", "voiceover: \(host.lastCode)")
        #expect(host.core.playState.stacks == level.startStacks, "voiceover: stacks \(host.core.playState.stacks)")
        #expect(host.core.playState.movesSpent == Self.movesBeforeCheck,
                "voiceover: moves \(host.core.playState.movesSpent)")
        session.append(try host.checkpoint("voiceover"))

        // 6. check: Check (Space) commits a board that does not solve; moves remain, so the play is blocked and the
        // status line names its first failure.
        #expect(host.core.playState.stacks != entry.target, "check: the script reached the target early")
        host.view.perform(.check)
        try host.drain()
        var blocked: Bool = false
        if case .blocked = host.core.playState.status { blocked = true }
        #expect(host.lastCode == "accepted", "check: \(host.lastCode)")
        #expect(blocked, "check: the status is \(host.core.playState.status)")
        let failure: String? = SpireGuideFeedback.sentence(for: host.core.playState.status, level: level,
                                                           stacks: host.core.playState.stacks)
        #expect(failure != nil && host.guide.shownText == failure,
                "check: the status shows \(host.guide.shownText ?? "nil"), not \(failure ?? "nil")")
        #expect(host.guideLog.announcements.last == failure, "check: the failure is announced")
        session.append(try host.checkpoint("check"))

        // 7. undo: ⌘Z undoes the commit; the play is playing again with the same stacks and moves.
        let stacksBeforeUndo: SpireStacks = host.core.playState.stacks
        host.view.perform(.undo)
        try host.drain()
        #expect(host.lastCode == "accepted", "undo: \(host.lastCode)")
        #expect(host.core.playState.status == .playing, "undo: the status is \(host.core.playState.status)")
        #expect(host.core.playState.stacks == stacksBeforeUndo
                && host.core.playState.movesSpent == Self.movesBeforeCheck, "undo")
        session.append(try host.checkpoint("undo"))

        // 8. solve: Tab to the witness plinth, the digit of its kind and Return (the witness place), then Check:
        // cas-001 is solved and its solution is kept.
        try Self.selectPlinth(solving.cell, on: host)
        let outputsBeforeSolve: Int = host.outputs.outputs.count
        host.view.perform(.arm(solving.kind + 1))
        host.view.perform(.place)
        let solveActions: [ColorAlchemySpiresAction] = Self.actions(of: host, from: outputsBeforeSolve)
        try host.drain()
        #expect(solveActions.count == 1 && Self.isPlace(solveActions.first, cell: solving.cell, kind: solving.kind),
                "solve: the keys sent \(solveActions)")
        #expect(host.core.playState.stacks == entry.target, "solve: \(host.core.playState.stacks)")
        host.view.perform(.check)
        try host.drain()
        #expect(host.lastCode == "accepted", "solve: \(host.lastCode)")
        #expect(host.core.playState.status == .solved, "solve: the status is \(host.core.playState.status)")
        #expect(host.core.progress.solved.contains(Self.levelID), "solve: the solve is recorded")
        let kept: SpireKeptSolution? = host.core.keptSolution(level: Self.levelID)
        #expect(kept != nil, "solve: no kept solution")
        #expect(kept?.moves == host.core.playState.movesSpent, "solve: kept \(String(describing: kept))")
        #expect(host.core.outcome?.code == PuzzleCoreParts.solvedCode, "solve: outcome")
        session.append(try host.checkpoint("solve"))

        // 9 … 12 and the transcript (shared): save, restore into a new core and host, watch-start, watch-end; the
        // 12 names checked and the transcript compared (or written with VC_WRITE_GOLDENS=1).
        try PuzzleSessionScript.saveRestoreWatch(
            host: &host, session: &session, seed: Self.seed, watchCount: kept?.actions.count, tail: Self.tail,
            makeHost: { (core: ColorAlchemySpiresExperienceCore) throws -> ColorAlchemySpiresSessionHost in
                try ColorAlchemySpiresSessionHost(core: core, guideStarted: true)
            },
            sameShown: { (watched: ColorAlchemySpiresState, saved: ColorAlchemySpiresState) -> Bool in
                watched.stacks == saved.stacks
            },
            pinned: { () throws -> SessionTranscript in
                try RegressionFixtures.pinnedTranscript(bundle: Bundle.module)
            },
            record: record)
        #expect(host.core.watchPosition == nil && host.core.levelID == Self.levelID, "the restored host ends idle")
    }
}
#endif
