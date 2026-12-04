// HarmonicArchipelagoSessionTests — feature R03-G04-09 T-R03G0409-021 (agent K) (FR-R03G0409-007, 012;
// SC-R03G0409-004; US3; clarification 3; analysis amendments A1, A2; data-model.md §Session transcript). One scripted
// session on one simulator host joins the input view (`HarmonicArchipelagoInputView`), the experience core
// (`HarmonicArchipelagoExperienceCore`, seed 0, ha-001, driven by the shared `CoreDriver`), the guide panel
// (`HarmonicArchipelagoGuideView`, the status line) and the lit drawing (`HarmonicArchipelagoLitDrawing`, tier 0,
// beat 0, the interaction's camera) and runs 12 checkpoints in this order, as Prism Symphony's session of
// R03-G03-09 in Archipelago's terms:
//   fresh, tutorial, stale, twist, voiceover, check, undo, solve, save, restore, watch-start, watch-end.
// The host plays the presenter's part (no presenter before X-R03-G04): every output of the input view is drained in
// order, its actions are applied to the core as `ExperienceAction`s (`island.tuneMode`, `island.tunePhase`,
// `island.setMode`, `island.setPhase`, `play.undo`, `play.redo`, `play.restart`, `play.commit`), a refusal of the
// rules is turned into feedback with `HarmonicArchipelagoInteraction.rejected(_:action:state:)` (cue, then the
// announcement when the reason has one), and the view is updated with the preview snapshot, the play state and the
// next tick (the driver's tick + 1). Other controls (`level.open`, `watch.*`) go through `CoreDriver.act`. The status
// line shows, by priority, the last refusal text, the watching text ("Step p of n") or
// `ArchipelagoGuideFeedback.sentence(for:level:settings:)` of the play status (Core), over the idea card and the
// tutorial instruction (`ArchipelagoTutorial.instruction`) once the panel has been presented. Clues follow the
// standard settings resolved against the fixed standard system flags (`GuideSystemFlags.standard`: off), never the
// simulator's own accessibility settings, so the frame is reproducible.
// Script (A1, A2; ha-001's witness is mode +1 then phase +1 twice on island 0, 3 tunes, budget 7):
//   - stale: a phase tune at tick lastTick − 1 is refused `r03-g04.staleTick` silently by design (cue `none`, no
//     text, R03-G04-01), so the checkpoint also opens the locked ha-002, refused `r03-g04.locked` with its text shown
//     and announced; both refusals leave the digest and the save unchanged;
//   - twist: a synthetic twist on island 0's crown through the view's internal `send(_:)` (3 tangential moves of
//     0.375 step travels, one place): one `tunePhase` by +1;
//   - voiceover: one VoiceOver increment and one activation of island 0's mode element: one `tuneMode` by +1;
//   - check: Check (Space) commits a setting that does not solve; the status names its first failure (the judge's
//     reason order) and the play is blocked (moves remain);
//   - undo: ⌘Z undoes the commit; the play is playing again with the same settings and moves;
//   - solve: Tab to island 0, → and Return (the second phase +1), then Check: ha-001 is solved and kept.
// At each checkpoint the session records, with the shared `SessionCheckpoint` (VisualCoreTestSupport):
//   - core: the state digest hex (`CoreDriver.digest(domain:)` with the experience id "r03-g04.harmonic-archipelago"
//     as builder domain, as `HarmonicArchipelagoSaveTests` computes it; the core writes its own domain
//     "r03-g04.harmonic-archipelago.v2" first);
//   - frame: the SHA-256 hex of the RGBA bytes of a 128 × 128 lit frame of what the player sees (the preview settings
//     with the selection highlighted at `highlightGain`, or the watched copy while watching);
//   - accessibility (A1): "status: <the status label's text>" and, per island element of the input view (mode and
//     fixed ids below the bridge base 100, phase ids 400 …), " | <label>: <accessibility value>".
// Each checkpoint prints `SessionCheckpoint.probe(code:)` with the host's last result code. The checkpoints are
// compared with `Fixtures/session-transcript.json` by the shared `SessionTranscript.checkOrWrite` (Harmonic Helix's
// parameters: the written path, no failure after writing, a missing fixture recorded and thrown); with
// `VC_WRITE_GOLDENS=1` the transcript is written to the source fixture instead. Every host is destroyed with no leaked
// GPU object and no lit part left. No clock, no random source, no wall-clock assertion. Explicit types, plain loops.
#if os(iOS)
import Foundation
import HarmonicArchipelagoCore
import Testing
import UIKit
import VisualCoreExperience
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreSimulation
import VisualCoreTestSupport
@testable import HarmonicArchipelagoExperience
@testable import HarmonicArchipelagoScene

/// The input view, the experience core, the guide panel and the lit drawing of one session (test only). The host
/// does what the presenter will do: drain the view's outputs, apply their actions to the core, report refusals and
/// update the view, the status line and the drawing.
@MainActor final class HarmonicArchipelagoSessionHost {
    /// The phone viewport of the input view, points (the viewport of HarmonicArchipelagoInputTests).
    static let viewFrame: CGRect = CGRect(x: 0, y: 0, width: 390, height: 844)
    /// The guide panel's frame, points.
    static let guideFrame: CGRect = CGRect(x: 0, y: 0, width: 390, height: 240)
    /// The frame edge in pixels (clarification 3).
    static let frameSize: Int = 128
    /// The beat of every drawn frame (clarification 3; membrane tick 0).
    static let beat: Int = 0
    /// The quality tier of every drawn frame (the richest look).
    static let tier: Int = 0
    /// The first bridge control id: island mode and fixed elements have ids below it.
    static let bridgeBase: Int = HarmonicArchipelagoPicking.bridgeBase
    /// The first island phase control id (400 + i).
    static let phaseBase: Int = HarmonicArchipelagoPicking.phaseElementBase
    /// The first id past the island phase controls.
    static let phaseEnd: Int = HarmonicArchipelagoInputView.phaseIDEnd
    /// The identifier prefix of the input view's object elements.
    static let elementPrefix: String = "scene-object-"

    /// The core and the tick of its last action (the shared driver).
    private(set) var driver: CoreDriver<HarmonicArchipelagoExperienceCore>
    let view: HarmonicArchipelagoInputView
    let guide: HarmonicArchipelagoGuideView
    let outputs: ArchipelagoOutputLog
    let guideLog: ArchipelagoGuideLog
    let drawing: HarmonicArchipelagoLitDrawing
    let renderHost: RenderHost
    /// The guide settings resolved against the fixed standard system flags (clues off on `system`).
    let comfort: GuideComfort
    /// The tutorial step shown (0 tune, 1 check, 2 back, 3 free), from the core's progress and the accepted events.
    private(set) var tutorialStep: Int
    /// Whether the tutorial and status panel has been presented.
    var guideStarted: Bool
    /// The text of the last refusal, shown until the next accepted action.
    private(set) var refusalText: String?
    /// The cues of every refusal, "<cue>@<island or -1>", in order.
    private(set) var cues: [String] = []
    /// The result code of the last action applied.
    private(set) var lastCode: String = "accepted"
    /// The outputs of `outputs` already drained.
    private var drained: Int = 0

    /// The driven core.
    var core: HarmonicArchipelagoExperienceCore { driver.core }

    /// A host over `core` at its play: the play's settings frame the interaction and the drawing.
    init(core: HarmonicArchipelagoExperienceCore, guideStarted: Bool) throws {
        let level: HarmonicArchipelagoLevel = core.play.level
        let tier0: ArchipelagoLook = try ArchipelagoLookTable.standard.look(tier: Self.tier)
        let log: ArchipelagoOutputLog = ArchipelagoOutputLog()
        let inputView: HarmonicArchipelagoInputView = HarmonicArchipelagoInputView()
        inputView.frame = Self.viewFrame
        inputView.layoutIfNeeded()
        inputView.onOutput = { (output: ArchipelagoInteractionOutput) in
            log.record(output)
        }
        let announced: ArchipelagoGuideLog = ArchipelagoGuideLog()
        let panel: HarmonicArchipelagoGuideView = HarmonicArchipelagoGuideView()
        panel.announcer = { (text: String) in announced.announcements.append(text) }
        panel.frame = Self.guideFrame
        panel.layoutIfNeeded()
        let lit: HarmonicArchipelagoLitDrawing = HarmonicArchipelagoLitDrawing(level: level,
                                                                               settings: core.playState.settings,
                                                                               look: tier0, reduceFlashing: false)
        lit.setBeat(Self.beat)
        self.driver = CoreDriver<HarmonicArchipelagoExperienceCore>(core: core, tick: core.playState.lastTick)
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
    static func experienceAction(_ move: HarmonicArchipelagoAction) -> ExperienceAction {
        switch move {
        case .tuneMode(let island, let by, let tick):
            return ExperienceAction(control: "island.tuneMode", values: [Double(island), Double(by)], step: tick)
        case .tunePhase(let island, let by, let tick):
            return ExperienceAction(control: "island.tunePhase", values: [Double(island), Double(by)], step: tick)
        case .setMode(let island, let index, let tick):
            return ExperienceAction(control: "island.setMode", values: [Double(island), Double(index)], step: tick)
        case .setPhase(let island, let step, let tick):
            return ExperienceAction(control: "island.setPhase", values: [Double(island), Double(step)], step: tick)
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
            let output: ArchipelagoInteractionOutput = outputs.outputs[drained]
            drained += 1
            present(output.feedback)
            for move in output.actions { _ = apply(move) }
        }
        try sync()
    }

    /// Applies one play action to the core at its own tick. An accepted action clears the refusal text, advances
    /// the tutorial and moves the driver's tick up to the action's; a refusal of the play's rules is reported through
    /// `HarmonicArchipelagoInteraction.rejected(_:action:state:)`.
    @discardableResult
    func apply(_ move: HarmonicArchipelagoAction) -> ActionResult {
        let result: ActionResult = driver.core.apply(Self.experienceAction(move))
        lastCode = result.code
        if result.isAccepted {
            refusalText = nil
            advanceTutorial(after: move)
            driver.tick = max(driver.tick, move.tick)
            return result
        }
        // The core refused without a change, so the same play refuses the same action with the typed reason.
        var probe: HarmonicArchipelagoPlay = core.play
        if case .failure(let rejected) = probe.apply(move), let interaction = view.interaction {
            present(interaction.rejected(rejected, action: move, state: core.playState))
        }
        return result
    }

    /// Applies a control that is not a play action (level, watching, settings) at the driver's next tick, then
    /// updates.
    @discardableResult
    func act(_ control: String, _ values: [Double] = []) throws -> ActionResult {
        let result: ActionResult = driver.act(control, values)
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
    func present(_ feedback: [ArchipelagoFeedback]) {
        for item in feedback {
            switch item {
            case .cue(let cue, island: let island):
                cues.append("\(cue.rawValue)@\(island ?? -1)")
            case .announce(let text):
                refusalText = text
            }
        }
    }

    /// The tutorial events of R03-G04-07 (`ArchipelagoTutorial.event(for:)`): an accepted tune or set completes step
    /// `tune`; a solve of ha-001 completes step `check`. Other actions complete nothing.
    func advanceTutorial(after move: HarmonicArchipelagoAction) {
        switch move {
        case .tuneMode, .tunePhase, .setMode, .setPhase:
            if tutorialStep == 0 { tutorialStep = 1 }
        case .commit:
            if tutorialStep == 1, core.levelID == "ha-001", core.playState.status == .solved { tutorialStep = 2 }
        case .undo, .redo, .restart:
            break
        }
    }

    /// Hands the view the preview snapshot, the play state and the next tick, and refreshes the panel.
    func sync() throws {
        let state: HarmonicArchipelagoState = core.playState
        let settings: ArchipelagoSettings = view.interaction?.previewSettings(state) ?? state.settings
        let snapshot: ArchipelagoSceneSnapshot = try HarmonicArchipelagoSceneCompiler.compile(
            core.play.level, settings: settings, tick: 0, tier: Self.tier)
        view.update(level: core.play.level, snapshot: snapshot, state: state, tick: driver.tick + 1)
        showGuide()
    }

    /// Shows the refusal, watching or status sentence over the idea card and the tutorial instruction once the panel
    /// is presented.
    func showGuide() {
        guard guideStarted else { return }
        let enabled: Bool = core.settings.tutorial
        let instruction: String? = ArchipelagoTutorial.instruction(
            progress: ArchipelagoTutorial.restore(step: tutorialStep), levelID: core.levelID, enabled: enabled)
        let card: String? = ArchipelagoTutorial.ideaCard(levelID: core.levelID, progress: core.progress,
                                                         enabled: enabled)
        let state: HarmonicArchipelagoState = core.playState
        let status: String? = ArchipelagoGuideFeedback.sentence(for: state.status, level: core.play.level,
                                                                settings: state.settings)
        let feedback: String? = refusalText ?? core.watchText ?? status
        guide.show(instruction: instruction, card: card, feedback: feedback)
    }

    // MARK: Checkpoint values

    /// The state digest of the core as the engine computes it (builder domain the experience id).
    func coreDigest() throws -> String {
        try driver.digest(domain: HarmonicArchipelagoSessionTests.experienceID)
    }

    /// The SHA-256 hex of the RGBA bytes of the 128 × 128 lit frame of what the player sees now.
    func frameDigest(_ label: String) throws -> String {
        let settings: ArchipelagoSettings
        var selection: ArchipelagoSelection? = nil
        if let watching = core.watchState {
            settings = watching.play.state.settings
        } else {
            settings = view.interaction?.previewSettings(core.playState) ?? core.playState.settings
            selection = view.interaction?.selection
        }
        drawing.update(settings: settings)
        drawing.camera = view.interaction?.camera
        drawing.setSelection(selection, gain: ArchipelagoInputSettings.standard.highlightGain)
        drawing.setClues(level: core.play.level, on: comfort.clues)
        drawing.setReduceMotion(false)
        drawing.setBeat(Self.beat)
        let image: StillImage = try renderHost.renderOffscreen(width: Self.frameSize, height: Self.frameSize,
                                                               time: 0)
        #expect(drawing.sceneReason == nil, "\(label): \(drawing.sceneReason ?? "")")
        #expect(drawing.fallbackReason == nil, "\(label): \(drawing.fallbackReason ?? "")")
        #expect(drawing.interferenceReason == nil, "\(label): \(drawing.interferenceReason ?? "")")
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

    /// Whether control `id` is an island element: a mode or fixed element (0 ..< 100) or a phase element (400 + i).
    static func isIslandControl(_ id: Int) -> Bool {
        (id >= 0 && id < bridgeBase) || (id >= phaseBase && id < phaseEnd)
    }

    /// The status label's text (its text; `UILabel.accessibilityLabel` is nil outside VoiceOver) and every island
    /// element's label and value (amendment A1: the guide label plus each island element).
    func accessibilityValue() -> String {
        let label: UILabel = guide.label
        let status: String = label.isHidden ? "" : (label.text ?? "")
        var text: String = "status: \(status)"
        for element in view.objectElements {
            guard let id = Self.controlID(element), Self.isIslandControl(id) else { continue }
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
        HarmonicArchipelagoLitStillTests.finish(renderHost, label)
        #expect(drawing.gpuParts == 0, "\(label): \(drawing.gpuParts) lit parts left")
    }
}

@Suite(.serialized) @MainActor struct HarmonicArchipelagoSessionTests {
    /// The experience id the engine uses as the digest builder's domain (`HarmonicArchipelagoSaveTests.experienceID`).
    static let experienceID: String = "r03-g04.harmonic-archipelago"
    /// The seed of the session (the game is seed-independent; the catalog is bundled).
    static let seed: UInt64 = 0
    /// The session's level.
    static let levelID: String = "ha-001"
    /// The locked level opened at the stale checkpoint (catalog number 2).
    static let lockedNumber: Int = 2
    /// The 12 checkpoints of clarification 3, in order.
    static let names: [String] = ["fresh", "tutorial", "stale", "twist", "voiceover", "check", "undo", "solve",
                                  "save", "restore", "watch-start", "watch-end"]
    /// The most `watch.step` actions tried (a kept solution holds at most 64 actions).
    static let maxWatchSteps: Int = 80
    /// The island of the twist, the VoiceOver tune and the solving tune (ha-001's adjustable island, A2).
    static let scriptIsland: Int = 0
    /// The twist of the touch tune: moves of `twistArc` step travels each (1.125 travels, one place).
    static let twistMoves: Int = 3
    /// The tangential arc of one twist move, in step travels.
    static let twistArc: Double = 0.375
    /// The moves spent before the failing commit (the twist and the VoiceOver tune).
    static let movesBeforeCheck: Int = 2
    /// The source fixture written with `VC_WRITE_GOLDENS=1`.
    static let fixtureSource: URL = RegressionFixtures.sourceURL(testFile: #filePath,
                                                                  name: RegressionFixtures.sessionTranscriptName)

    // MARK: - Helpers

    /// The code of a rule refusal as `ActionResult.code` gives it.
    static func rule(_ code: String) -> String {
        "action.rule." + code
    }

    /// The actions of the outputs of `host` from index `start` on, in order.
    static func actions(of host: HarmonicArchipelagoSessionHost, from start: Int) -> [HarmonicArchipelagoAction] {
        var out: [HarmonicArchipelagoAction] = []
        var index: Int = start
        while index < host.outputs.outputs.count {
            out.append(contentsOf: host.outputs.outputs[index].actions)
            index += 1
        }
        return out
    }

    /// Selects island `island` with Tab (at most one press per island and one more, so an island that cannot be
    /// chosen stops the loop).
    static func selectIsland(_ island: Int, on host: HarmonicArchipelagoSessionHost) throws {
        var presses: Int = 0
        let limit: Int = host.core.play.level.islands.count + 1
        while host.view.interaction?.selection != .island(island) && presses < limit {
            host.view.perform(.nextIsland)
            presses += 1
        }
        try host.drain()
        #expect(host.view.interaction?.selection == .island(island), "island \(island) is not selectable with Tab")
    }

    /// Whether `action` is a tune of `island`'s `kind` control by `by`.
    static func isTune(_ action: HarmonicArchipelagoAction?, island: Int, phase: Bool, by: Int) -> Bool {
        guard let action else { return false }
        switch action {
        case .tunePhase(let moved, let amount, _):
            return phase && moved == island && amount == by
        case .tuneMode(let moved, let amount, _):
            return !phase && moved == island && amount == by
        default:
            return false
        }
    }

    // MARK: - T-R03G0409-021 (FR-007; SC-004)

    @Test func sessionMatchesThePinnedTranscript() async throws {
        let curriculum: ArchipelagoCurriculum = try ArchipelagoCurriculum.load()
        let entry: ArchipelagoCurriculumEntry = try HarmonicArchipelagoLitStillTests.entry(Self.levelID,
                                                                                         in: curriculum)
        let island: Int = Self.scriptIsland
        var session: [SessionCheckpoint] = []

        // 1. fresh: the prepared core, the composed host; the tutorial is not presented yet.
        let prepared: HarmonicArchipelagoExperienceCore =
            try await HarmonicArchipelagoExperienceCore.prepare(seed: Self.seed)
        var host: HarmonicArchipelagoSessionHost = try HarmonicArchipelagoSessionHost(core: prepared,
                                                                                      guideStarted: false)
        #expect(host.core.levelID == Self.levelID, "the session opens \(host.core.levelID)")
        #expect(host.core.playState.status == .playing && host.core.playState.movesSpent == 0, "fresh play")
        #expect(host.guide.shownText == nil, "fresh: the panel shows nothing yet")
        #expect(entry.level.islands[island].hasPhaseControl && entry.level.islands[island].hasModeControl,
                "fresh: island \(island) has both controls")
        var islandElements: Int = 0
        for element in host.view.objectElements {
            if let id = HarmonicArchipelagoSessionHost.controlID(element),
               HarmonicArchipelagoSessionHost.isIslandControl(id) {
                islandElements += 1
            }
        }
        #expect(islandElements >= entry.level.islands.count, "fresh: island elements \(islandElements)")
        session.append(try host.checkpoint("fresh"))

        // 2. tutorial: the panel shows and announces step 1 of the tutorial ("tune").
        host.guideStarted = true
        host.showGuide()
        let tuneText: String = ArchipelagoTutorial.text(stepID: "tune")
        #expect(host.guide.shownText == tuneText, "tutorial: \(host.guide.shownText ?? "nil")")
        #expect(host.guideLog.announcements.last == tuneText, "tutorial: the instruction is announced")
        session.append(try host.checkpoint("tutorial"))

        // 3. stale (A1): a phase tune older than the play's last tick is refused with the digest unchanged; the
        // refusal reaches the player as its cue only (staleTick has no spoken text, R03-G04-01). The locked ha-002 is
        // then refused, digest unchanged, and its text is shown and announced.
        let digestBeforeStale: String = try host.coreDigest()
        let saveBeforeStale: HarmonicArchipelagoSave = host.core.save
        let cuesBefore: Int = host.cues.count
        let staleMove: HarmonicArchipelagoAction = .tunePhase(island: island, by: 1,
                                                             tick: host.core.playState.lastTick - 1)
        let stale: ActionResult = host.apply(staleMove)
        try host.drain()
        let staleCode: String = PuzzleRuleCode<ArchipelagoCodes>.play(ArchipelagoRejection.staleTick.rawValue)
        #expect(stale.code == Self.rule(staleCode), "stale: \(stale.code)")
        #expect(try host.coreDigest() == digestBeforeStale, "stale: the digest changed")
        #expect(host.core.save == saveBeforeStale, "stale: the save changed")
        let staleCue: String = "\(ArchipelagoCue.none.rawValue)@\(island)"
        #expect(host.cues.count == cuesBefore + 1 && host.cues.last == staleCue,
                "stale: the refusal's cue was not delivered: \(host.cues)")
        #expect(host.guide.shownText == tuneText, "stale: the stale tick shows no text")
        let locked: ActionResult = try host.act("level.open", [Double(Self.lockedNumber)])
        #expect(locked.code == Self.rule(PuzzleRuleCode<ArchipelagoCodes>.locked),
                "stale: level.open \(Self.lockedNumber) gave \(locked.code)")
        #expect(try host.coreDigest() == digestBeforeStale, "stale: the locked refusal changed the digest")
        #expect(host.core.save == saveBeforeStale, "stale: the locked refusal changed the save")
        let lockedID: String = HarmonicArchipelagoPersistenceStillTests.id(Self.lockedNumber)
        if case .failure(let refusal) = host.core.progress.open(lockedID) {
            host.showRefusal(refusal.text)
            #expect(host.guideLog.announcements.last == refusal.text, "stale: the refusal is announced")
            #expect(host.guide.shownText == refusal.text, "stale: the refusal is shown")
        } else {
            Issue.record("stale: \(lockedID) opens on a fresh progress")
        }
        session.append(try host.checkpoint("stale"))

        // 4. twist (A2): a synthetic twist on island 0's crown through the view's internal handler, as
        // HarmonicArchipelagoInputTests drives it: one accepted phase tune by +1.
        let interaction: HarmonicArchipelagoInteraction = try #require(host.view.interaction)
        let shown: ArchipelagoSceneSnapshot = try HarmonicArchipelagoSceneCompiler.compile(
            entry.level, settings: interaction.previewSettings(host.core.playState), tick: 0,
            tier: HarmonicArchipelagoSessionHost.tier)
        let fixture: HarmonicArchipelagoInputTests.Fixture = HarmonicArchipelagoInputTests.Fixture(
            level: entry.level, state: host.core.playState, snapshot: shown,
            pickables: HarmonicArchipelagoPicking.pickables(shown))
        let touch: (touch: Vec2, twist: RingTwist?) = try #require(HarmonicArchipelagoInputTests.controlTouch(
            fixture, island: island, kind: .phase, camera: interaction.camera))
        let arc: Double = ArchipelagoInputSettings.standard.stepTravel * Self.twistArc
        let events: [PointerEvent] = HarmonicArchipelagoInputTests.twistDrag(from: touch.touch, twist: touch.twist,
                                                                             arc: arc, moves: Self.twistMoves)
        let stepsBeforeTwist: Int = host.core.playState.settings.steps[island]
        let outputsBeforeTwist: Int = host.outputs.outputs.count
        for event in events {
            host.view.send(event)
        }
        let twistActions: [HarmonicArchipelagoAction] = Self.actions(of: host, from: outputsBeforeTwist)
        try host.drain()
        #expect(twistActions.count == 1, "twist: the twist gave \(twistActions)")
        #expect(Self.isTune(twistActions.first, island: island, phase: true, by: 1), "twist: \(twistActions)")
        #expect(host.lastCode == "accepted", "twist: \(host.lastCode)")
        let wantStep: Int = (stepsBeforeTwist + 1) % entry.level.islands[island].steps
        #expect(host.core.playState.settings.steps[island] == wantStep,
                "twist: steps \(host.core.playState.settings.steps)")
        #expect(host.core.playState.movesSpent == 1, "twist: moves \(host.core.playState.movesSpent)")
        #expect(host.guide.shownText == ArchipelagoTutorial.text(stepID: "check"), "twist: the tutorial advances")
        session.append(try host.checkpoint("twist"))

        // 5. voiceover (A2): one VoiceOver increment and one activation of island 0's mode element: one accepted mode
        // tune by +1.
        var modeElement: UIAccessibilityElement? = nil
        for element in host.view.objectElements where HarmonicArchipelagoSessionHost.controlID(element) == island {
            modeElement = element
        }
        let element: UIAccessibilityElement = try #require(modeElement)
        let modeBeforeVoiceOver: Int = host.core.playState.settings.modes[island]
        let outputsBeforeVoiceOver: Int = host.outputs.outputs.count
        element.accessibilityIncrement()
        _ = element.accessibilityActivate()
        let voiceOverActions: [HarmonicArchipelagoAction] = Self.actions(of: host, from: outputsBeforeVoiceOver)
        try host.drain()
        #expect(voiceOverActions.count == 1, "voiceover: \(voiceOverActions)")
        #expect(Self.isTune(voiceOverActions.first, island: island, phase: false, by: 1),
                "voiceover: \(voiceOverActions)")
        #expect(host.lastCode == "accepted", "voiceover: \(host.lastCode)")
        let wantMode: Int = (modeBeforeVoiceOver + 1) % entry.level.islands[island].modes.count
        #expect(host.core.playState.settings.modes[island] == wantMode,
                "voiceover: modes \(host.core.playState.settings.modes)")
        #expect(host.core.playState.movesSpent == Self.movesBeforeCheck,
                "voiceover: moves \(host.core.playState.movesSpent)")
        session.append(try host.checkpoint("voiceover"))

        // 6. check (A2): Check (Space) commits a setting that does not solve; moves remain, so the play is blocked
        // and the status line names its first failure.
        #expect(host.core.playState.settings != entry.target, "check: the script reached the target early")
        #expect(entry.level.budget > Self.movesBeforeCheck, "check: budget \(entry.level.budget)")
        host.view.perform(.check)
        try host.drain()
        var blocked: Bool = false
        if case .blocked = host.core.playState.status { blocked = true }
        #expect(host.lastCode == "accepted", "check: \(host.lastCode)")
        #expect(blocked, "check: the status is \(host.core.playState.status)")
        let failure: String? = ArchipelagoGuideFeedback.sentence(for: host.core.playState.status,
                                                                 level: entry.level,
                                                                 settings: host.core.playState.settings)
        #expect(failure != nil && host.guide.shownText == failure,
                "check: the status shows \(host.guide.shownText ?? "nil"), not \(failure ?? "nil")")
        #expect(host.guideLog.announcements.last == failure, "check: the failure is announced")
        session.append(try host.checkpoint("check"))

        // 7. undo: ⌘Z undoes the commit; the play is playing again with the same settings and moves.
        let settingsBeforeUndo: ArchipelagoSettings = host.core.playState.settings
        host.view.perform(.undo)
        try host.drain()
        #expect(host.lastCode == "accepted", "undo: \(host.lastCode)")
        #expect(host.core.playState.status == .playing, "undo: the status is \(host.core.playState.status)")
        #expect(host.core.playState.settings == settingsBeforeUndo
                && host.core.playState.movesSpent == Self.movesBeforeCheck, "undo")
        session.append(try host.checkpoint("undo"))

        // 8. solve (A2): Tab to island 0, → and Return (the second phase tune by +1), then Check: ha-001 is solved
        // and its solution is kept.
        try Self.selectIsland(island, on: host)
        let outputsBeforeSolve: Int = host.outputs.outputs.count
        host.view.perform(.phaseUp)
        host.view.perform(.apply)
        let solveActions: [HarmonicArchipelagoAction] = Self.actions(of: host, from: outputsBeforeSolve)
        try host.drain()
        #expect(Self.isTune(solveActions.first, island: island, phase: true, by: 1) && solveActions.count == 1,
                "solve: the keys sent \(solveActions)")
        #expect(host.core.playState.settings == entry.target, "solve: \(host.core.playState.settings)")
        host.view.perform(.check)
        try host.drain()
        #expect(host.lastCode == "accepted", "solve: \(host.lastCode)")
        #expect(host.core.playState.status == .solved, "solve: the status is \(host.core.playState.status)")
        #expect(host.core.progress.solved.contains(Self.levelID), "solve: the solve is recorded")
        let kept: ArchipelagoKeptSolution? = host.core.keptSolution(level: Self.levelID)
        #expect(kept != nil, "solve: no kept solution")
        #expect(kept?.moves == host.core.playState.movesSpent, "solve: kept \(String(describing: kept))")
        #expect(host.core.outcome?.code == HarmonicArchipelagoExperienceCore.solvedCode, "solve: outcome")
        session.append(try host.checkpoint("solve"))

        // 9. save: the canonical save bytes of the solved session.
        let payload: Data = try host.core.snapshotPayload()
        let savedDigest: String = try host.coreDigest()
        let saved: HarmonicArchipelagoSave = host.core.save
        #expect(payload == saved.encoded(), "save: the payload is the canonical save")
        session.append(try host.checkpoint("save"))

        // 10. restore: the save decoded into a new core, shown by a new input view, panel and drawing.
        host.finish("session before restore")
        let restored: HarmonicArchipelagoExperienceCore =
            try HarmonicArchipelagoExperienceCore.restore(payload: payload, seed: Self.seed)
        host = try HarmonicArchipelagoSessionHost(core: restored, guideStarted: true)
        #expect(try host.coreDigest() == savedDigest, "restore: the digest differs from the saved one")
        #expect(host.core.save == saved, "restore: the restored save differs")
        #expect(host.core.dropped == 0, "restore: \(host.core.dropped) kept solutions dropped")
        #expect(host.core.watchPosition == nil, "restore: watching was restored")
        #expect(host.view.interaction?.selection == nil, "restore: the new view has no selection")
        session.append(try host.checkpoint("restore"))

        // 11. watch-start: the kept solution of ha-001 on a fresh copy, position 0.
        let started: ActionResult = try host.act("watch.start", [1])
        #expect(started.isAccepted, "watch-start: \(started.code)")
        let count: Int = host.core.watchPosition?.count ?? -1
        #expect(count > 0 && count == kept?.actions.count, "watch-start: the kept solution holds \(count) actions")
        #expect(host.core.watchText == "Step 0 of \(count)", "watch-start: \(host.core.watchText ?? "nil")")
        #expect(host.guide.shownText == host.core.watchText, "watch-start: the status shows the watching text")
        #expect(try host.coreDigest() == savedDigest, "watch-start: watching changed the digest")
        session.append(try host.checkpoint("watch-start"))

        // 12. watch-end: step to the end with the shared loop (the next step is refused watch-end, digest
        // unchanged), then stop.
        let watcher: HarmonicArchipelagoSessionHost = host
        let run: WatchRun = try WatchRun.watchToEnd(
            limit: Self.maxWatchSteps,
            step: { () throws -> ActionResult in try watcher.act("watch.step") },
            digest: { () throws -> String in try watcher.coreDigest() })
        #expect(run.ended, "watch-end: watching did not end within \(Self.maxWatchSteps) steps")
        #expect(run.end?.code == Self.rule(PuzzleRuleCode<ArchipelagoCodes>.watchEnd),
                "watch-end: step \(run.steps + 1): \(run.end?.code ?? "nil")")
        #expect(!run.refusalChangedDigest, "watch-end: the refused step changed the digest")
        #expect(run.steps == count, "watch-end: \(run.steps) steps of \(count)")
        #expect(host.core.watchText == "Step \(count) of \(count)", "watch-end: \(host.core.watchText ?? "nil")")
        let watched: HarmonicArchipelagoState? = host.core.watchState?.play.state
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

        // The transcript: 12 named checkpoints in order, compared (or written with VC_WRITE_GOLDENS=1) by the shared
        // tail with Harmonic Helix's parameters.
        var names: [String] = []
        for checkpoint in session { names.append(checkpoint.name) }
        #expect(names == Self.names, "the session ran \(names)")
        try SessionTranscript.checkOrWrite(
            session, names: Self.names, fixture: Self.fixtureSource,
            writtenName: .path, failAfterWriting: false, loadFailure: .recordMissingAndThrow,
            pinned: { () throws -> SessionTranscript in
                try RegressionFixtures.pinnedTranscript(bundle: Bundle.module)
            },
            record: { (text: String) in Issue.record(Comment(rawValue: text)) })
    }
}
#endif
