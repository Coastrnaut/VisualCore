// HarmonicHelixPresenter — feature R03-G01-10 T-R03G0110-008 (agent C) (FR-R03G0110-002, 004; research R2; plan
// "Architecture and flow", "Context lifecycle"; contract specs/r03-g01-10-implementation-lock-and-device-read/
// contracts/api.md). The adapter of Harmonic Helix to the shared experience host. It adds no rule, look or shader: it
// routes the R03-G01-04 … 09 pieces. R03-G02-10 T-R03G0210-005: the input view's holder is the shared
// `SingleViewHost` ("hh.input.host") and the panel wraps its UIKit views with the shared `HostedUIView` (VisualCoreUI).
// R03-G04-10 (T-R03G0410-007): adopts the shared lifts L4 (`TierSnapshotCache`, the kept snapshot per tier and the
// compile count), L7 (`WarmProgramSet`, the three lit programs warmed in `setup`), L8 (`LitEffectSlot`, the effect
// scene and the drawn key, tier and orbit; `requiresLitFrame` false, the probe timing unchanged), L9 (the panel status
// is a `PuzzleStatusMirror` held by ``HarmonicHelixMirror``), L10 (`PuzzlePanelScaffold`: header, shared button rows
// and hosted views, identifiers from the port, no Hint button, hosted views tagged, 100 levels) and the
// `PuzzleCoreParts` outcome words, clue index and `PuzzleInputSource`. Every identifier, label, title, button order,
// summary sentence and GL call order is unchanged. One difference: when several lit programs fail to warm,
// ``HarmonicHelixPresenter/warmFailure`` now keeps the first failure instead of the last (the text format is the same).
// R03-G04-10 (T-R03G0410-031…033): adopts PuzzleHintSearch, PuzzleMessenger and GuideAcknowledgement.
// R03-G05-10 (T-R03G0510-007): adopts the shared lifts P7 (`GuideTutorialSteps`, the tutorial step rule, and
// `PuzzleGuideText`, the guide update without a note; Helix passes its status sentence, "" while playing, and its own
// hint level) and P8 (`CueLog`, the bounded cue log, limit ``HarmonicHelixPresenter/cueLogLimit``). Helix's core is
// no `PuzzleExperienceCore`, so the puzzle-core lifts (P6, `requestNext`, `PuzzleStatusMirror.fill`) do not apply.
// Every sentence, step and order of effects is unchanged.
// R03-G06-10 (T-R03G0610-007): adopts the shared lifts Q1 (`GuideTutorialState` over `HelixTutorial`, the tutorial
// step and the dismissed idea cards; ``HarmonicHelixPresenter/tutorialStep`` reads it), Q4
// (`PuzzleMessenger.sendMoves`, the move loop of `deliver`), Q7 (`LevelListView.follow`, the list's own progress
// instead of a `listedProgress` copy) and Q8 (`PuzzleGuideWiring`, the guide and level-list closures of `init`). Q2,
// Q3, Q5 and Q6 do not fit Helix's types and are not adopted. Every sentence, step and order of effects is unchanged.
//
// Drawing: the shown play is the open level's play, or the watched copy while watching. Its scene is
// `HarmonicHelixSceneCompiler.compile(level, steps:, spinTick: HelixGolden.spin, tier: core.qualityTier)` at the
// preview steps of the active interaction (the dial steps with the pending turn applied); the snapshot is recompiled
// only when the shown level, the shown dial steps or the tier changed (the snapshot key; one kept snapshot per tier).
// It is drawn by `HarmonicHelixLitDrawing` inside the shared `EffectScene` (`HarmonicHelixPresentation.scene`) with
// the tier's look `HelixLookTable.standard.tiers[core.qualityTier]`; a tier change applies the look
// (`HarmonicHelixPresentation.apply`, uniforms and the glow graph, nothing rebuilt). The camera is the canvas
// interaction's bounded orbit; the selected spiral is highlighted (`HelixInputSettings.standard.highlightRim`); the
// clues follow `HelixComfort`; a solve celebrates with `HelixCelebration.glowFactor(t:reduced:)`.
//
// Lifecycle: `setup` compiles the three lit programs (spiral, ring, matte) through the registry's program cache, so
// the first frame finds them cached, and sets the effect scene up when a snapshot is already known (the shell
// describes the prepared core before the host exists). `teardown` tears the effect scene down (the lit drawing's
// `releaseGPU` path: every buffer, program and target), releases the warmed programs and drops the drawing; the next
// `setup` or frame builds it again. `shedCaches` releases the drawing's meshes (rebuilt from the CPU snapshot on the
// next frame) and drops the kept snapshots of other tiers. A compile error of the scene propagates from `draw` (the
// shell's failure view); a program failure is the lit drawing's own fail-closed fallback to the unlit picture.
//
// Comfort: the spin never moves on screen (every frame is drawn at the golden spin tick, `HelixGolden.spin`, the tick
// of every scenario frame and still; the rules' spin is evaluated by the commit). Reduce Motion gives the reduced
// celebration ramp; Reduce Flashing caps the celebration at the reduced ramp's 1.25 and adds the shared flash
// limiter (`EffectScene.reduceFlashing`).
//
// Input: canvas touches go to the presenter's `HarmonicHelixInteraction` (picking with the drawn snapshot and the
// view size); the panel holds `HarmonicHelixInputView` (hardware keys, VoiceOver and Switch Control dials) with its own
// interaction of the same level. Every action either produces is sent through the `ExperienceActionPort` (the engine
// supplies the tick); a rule refusal of a play action is turned into feedback by `HarmonicHelixInteraction.rejected
// (_:action:state:)` on a copy of the refused play, other refusals into words. The latest source to select or preview
// owns the highlight and the preview; its pending turn clears the other's. Both interactions are made again when the
// shown level changes. The panel also has native buttons (`dial-N-minus`, `dial-N-plus`, `dial-N-start`, `undo`,
// `redo`, `restart`, `commit`, levels, watching and settings), the guide view (`hh.guide`, feedback sentence first)
// and the level list (`hh.levels`).
//
// Probes (FR-R03G0110-004): `HarmonicHelixFrameProbes.probes` of the Scene target (backdrop-top-left at
// (0.02, 0.02) and backdrop-bottom-right at (0.98, 0.98), class `dark`): the lit drawing clears black at every tier
// and the framing camera keeps every part inside the bounding sphere's cone, away from the corners. No probe is
// declared before the effect scene exists or while the lit drawing falls back (as Starlight Surveyors).
// `probeValues(_:)` gives the core's state for tests as the pairs `level` → "hh-001", `solved` → "false".
//
// No purchase, store, network or clock-driven rule: only presentation reads the event clock (the gesture timeouts).
#if os(iOS)
import Foundation
import HarmonicHelixCore
import HarmonicHelixScene
import SwiftUI
import UIKit
import VisualCoreEffects
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreSimulation
import VisualCoreUI

/// One dial row of the panel: the dial's index, its spoken label and its value ("step s of n").
struct HarmonicHelixDialRow: Equatable, Identifiable {
    /// The dial index, 0 … dials − 1.
    let id: Int
    /// The spoken label (`HarmonicHelixInteraction.controls(state:)`), for example "Cyan spiral 1, circles".
    let label: String
    /// The value, for example "step 3 of 16" (with ", pending +k" while a turn is pending).
    let value: String
    /// The dial's start step, sent by the dial's "Start" button.
    let start: Int
}

/// What the controls show: the latest state the presenter described. The shared status (level, moves, status line,
/// watching position, message, tutorial and clue settings, summary) is a `PuzzleStatusMirror` (R03-G04-10, L9); the
/// dial rows are Helix's own.
@MainActor
@Observable
final class HarmonicHelixMirror {
    /// The level, moves, status, watching, message, settings and summary the shared panel shows.
    let status: PuzzleStatusMirror = PuzzleStatusMirror()
    /// The dial rows of the shown level.
    var dials: [HarmonicHelixDialRow] = []
}

/// The key of a compiled snapshot: the shown level, the shown dial steps and the tier.
struct HarmonicHelixSnapshotKey: Hashable {
    /// The level id.
    let levelID: String
    /// The dial steps drawn.
    let steps: [Int]
    /// The quality tier, 0 … 3.
    let tier: Int
}

/// The lit drawing reports its fallback and releases its GPU objects for the shared `LitEffectSlot` (R03-G04-10 L8):
/// `fallbackReason` and `releaseGPU()` are its own public members.
extension HarmonicHelixLitDrawing: LitFallbackReporting {}

/// The presenter of Harmonic Helix (see the file header).
@MainActor
final class HarmonicHelixPresenter: ExperiencePresenter {
    /// The pure core this presenter draws.
    typealias Core = HarmonicHelixExperienceCore

    /// The spin tick of every frame: the golden one (0).
    static let spinTick: Int = HelixGolden.spin
    /// The most cue presentations kept in ``cueLog``.
    static let cueLogLimit: Int = 64
    /// The level count, 100.
    static let levelCount: Int = HarmonicHelixExperienceCore.levelNumbers.upperBound

    /// Whether Reduce Motion is on.
    let reduceMotion: Bool
    /// Whether Reduce Flashing is on.
    let reduceFlashing: Bool
    /// What the controls show.
    let mirror: HarmonicHelixMirror = HarmonicHelixMirror()
    /// The guide panel (tutorial, idea card, feedback; `hh.guide`).
    let guideView: HarmonicHelixGuideView = HarmonicHelixGuideView()
    /// The level list (`hh.levels`).
    let levelListView: HarmonicHelixLevelListView = HarmonicHelixLevelListView(list: HelixLevelList(progress: .fresh),
                                                                              progress: .fresh)
    /// The holder of the panel's input view (`hh.input.host`), swapped per level; the old view's gesture is cancelled.
    let inputHost: SingleViewHost = SingleViewHost(identifier: "hh.input.host")
    /// The system flags read for the clues (tests replace it).
    var systemFlags: @MainActor () -> HelixSystemFlags = {
        HelixSystemFlags(differentiateWithoutColor: UIAccessibility.shouldDifferentiateWithoutColor)
    }
    /// The event clock of the gesture timeouts, the `UITouch.timestamp` clock (tests replace it).
    var eventClock: @MainActor () -> Double = { ProcessInfo.processInfo.systemUptime }

    /// The canvas interaction of the shown level; nil before the first core.
    private(set) var canvas: HarmonicHelixInteraction?
    /// The level id the interactions belong to.
    private(set) var interactionLevelID: String?
    /// The source that last selected or previewed.
    private(set) var activeSource: PuzzleInputSource = .canvas
    /// The latest core seen.
    private(set) var latestCore: HarmonicHelixExperienceCore?
    /// The kept snapshot per tier with its key (the shared `TierSnapshotCache`, R03-G04-10 L4).
    private var snapshots: TierSnapshotCache<HarmonicHelixSnapshotKey, HelixSceneSnapshot> = TierSnapshotCache()
    /// The snapshot shown now and its key.
    private(set) var currentSnapshot: HelixSceneSnapshot?
    /// The key of ``currentSnapshot``.
    private(set) var currentKey: HarmonicHelixSnapshotKey?
    /// Scene compilations since creation (tests: a frame without a change compiles nothing).
    var compileCount: Int { snapshots.compileCount }
    /// The effect scene around the lit drawing and the key, tier and orbit the drawing holds (the shared
    /// `LitEffectSlot`, R03-G04-10 L8): no lit frame is required before the probes, as before.
    private let slot: LitEffectSlot<EffectScene, HarmonicHelixLitDrawing, HarmonicHelixSnapshotKey> =
        LitEffectSlot(requiresLitFrame: false, lit: HarmonicHelixPresentation.litDrawing(of:))
    /// The effect scene around the lit drawing; nil before setup and after teardown.
    var effect: EffectScene? { slot.effect }
    /// The programs compiled in `setup`, released in `teardown` (the shared `WarmProgramSet`, R03-G04-10 L7).
    private var warm: WarmProgramSet = WarmProgramSet()
    /// Why warming a program failed, if it did (the lit drawing then falls back on the first frame).
    var warmFailure: String? { warm.failure }
    /// The port of the controls (set by `makeControls` and `pointer`).
    private weak var port: ExperienceActionPort?
    /// The tutorial step and the levels whose idea card was acknowledged (the shared `GuideTutorialState`,
    /// R03-G06-10 Q1): a turn or set completes step 0, a solve of hh-001 step 1, a solve of hh-002 step 2.
    private var tutorial: GuideTutorialState<HelixTutorial> =
        GuideTutorialState(moveControls: HarmonicHelixPresenter.tutorialMoves, first: "hh-001", second: "hh-002")
    /// The tutorial step shown (0 turn, 1 check, 2 order, 3 free, 4 done).
    var tutorialStep: Int { tutorial.step }
    /// The message line and the way actions are sent (the shared `PuzzleMessenger`, R03-G04-10 T-R03G0410-032): a
    /// message is mirrored in the panel status, refreshes the guide and is announced by the guide view.
    private lazy var messenger: PuzzleMessenger = PuzzleMessenger(
        mirror: { [weak self] (text: String?) in self?.mirror.status.message = text },
        refresh: { [weak self] in
            guard let self else { return }
            if let core = self.latestCore { self.showGuide(core) }
        },
        announce: { [weak self] (text: String) in self?.guideView.announce(text) })
    /// The last refusal or announcement, shown until the next accepted action.
    var message: String? { messenger.message }
    /// The hint level shown (0 … 3), the game's own counter.
    private(set) var hintLevel: Int = 0
    /// The hint of the shown play keyed by its fingerprint and its search off the main actor (the shared
    /// `PuzzleHintSearch`, R03-G04-10 T-R03G0410-031).
    private let hints: PuzzleHintSearch<String> = PuzzleHintSearch()
    /// The hint sentence shown, nil without one.
    var hintText: String? { hints.text }
    /// The solve celebration's clock (the shared `GuideCelebrationClock`, R03-G03-10).
    private var celebration: GuideCelebrationClock = GuideCelebrationClock()
    /// The celebration factor of the last frame (tests).
    private(set) var lastCelebration: Double = 1
    /// The bounded log of the refusal cues (the shared `CueLog`, R03-G05-10 P8), at most ``cueLogLimit``.
    private var cues: CueLog<HelixCuePresentation> = CueLog(limit: HarmonicHelixPresenter.cueLogLimit)
    /// The presentations of the refusal cues, oldest first, at most ``cueLogLimit`` (tests and diagnostics).
    var cueLog: [HelixCuePresentation] { cues.entries }

    /// A presenter with the given accessibility settings.
    init(reduceMotion: Bool, reduceFlashing: Bool) {
        self.reduceMotion = reduceMotion
        self.reduceFlashing = reduceFlashing
        // The shared `PuzzleGuideWiring` (R03-G06-10 Q8) holds the presenter weakly, as the closures did.
        PuzzleGuideWiring.wire(self, guide: guideView, levels: levelListView,
                               acknowledge: { (owner: HarmonicHelixPresenter) in owner.acknowledge() },
                               hint: { (owner: HarmonicHelixPresenter) in owner.requestHint() },
                               open: { (owner: HarmonicHelixPresenter, id: String) in
                                   guard let port = owner.port, let number = Self.levelNumber(id) else { return }
                                   owner.send("level.open", [Double(number)], port: port)
                               },
                               refused: { (owner: HarmonicHelixPresenter, text: String) in owner.say(text) })
    }

    // MARK: Values read from the core

    /// The play drawn: the watched copy while watching, else the open level's play.
    static func shown(_ core: HarmonicHelixExperienceCore) -> (level: HarmonicHelixLevel, state: HarmonicHelixState,
                                                               watching: Bool) {
        if let watching = core.watchState { return (watching.play.level, watching.play.state, true) }
        return (core.play.level, core.playState, false)
    }

    /// The level number of a catalog id "hh-NNN", or nil.
    static func levelNumber(_ id: String) -> Int? {
        guard id.hasPrefix("hh-"), let number = Int(id.dropFirst(3)),
              HarmonicHelixExperienceCore.levelNumbers.contains(number) else { return nil }
        return number
    }

    /// The tier drawn: the core's, clamped to the look table.
    static func drawTier(_ core: HarmonicHelixExperienceCore) -> Int {
        min(max(core.qualityTier, 0), HelixLookTable.standard.tiers.count - 1)
    }

    /// The core's state for tests: `level` → the open level id, `solved` → "true" while the open play is solved.
    static func probeValues(_ core: HarmonicHelixExperienceCore) -> [String: String] {
        ["level": core.levelID, "solved": core.playState.status == .solved ? "true" : "false"]
    }

    /// The control and values of a play action of an interaction (the engine supplies the tick).
    static func control(for move: HarmonicHelixAction) -> (control: String, values: [Double]) {
        switch move {
        case .turn(let dial, let by, _): ("dial.turn", [Double(dial), Double(by)])
        case .set(let dial, let step, _): ("dial.set", [Double(dial), Double(step)])
        case .undo: ("play.undo", [])
        case .redo: ("play.redo", [])
        case .restart: ("play.restart", [])
        case .commit: ("play.commit", [])
        }
    }

    /// The panel's input view shown, nil before the first level.
    private var inputView: HarmonicHelixInputView? { inputHost.shown as? HarmonicHelixInputView }

    // MARK: Scene

    /// The snapshot of `level` at `steps` and `tier`: the kept one of that tier when its key matches, else compiled.
    private func snapshot(_ level: HarmonicHelixLevel, steps: [Int], tier: Int) throws -> HelixSceneSnapshot {
        let key: HarmonicHelixSnapshotKey = HarmonicHelixSnapshotKey(levelID: level.id, steps: steps, tier: tier)
        return try snapshots.value(key: key, tier: tier) {
            try HarmonicHelixSceneCompiler.compile(level, steps: steps, spinTick: Self.spinTick, tier: tier)
        }
    }

    /// The interaction that last selected or previewed: the panel's input view's or the canvas'.
    private var activeInteraction: HarmonicHelixInteraction? {
        if activeSource == .panel, let view = inputView { return view.interaction }
        return canvas
    }

    /// Brings the interactions, the shown snapshot and the input view in line with `core`: new interactions when the
    /// shown level changed, then the snapshot at the preview steps (compiled only when its key changed).
    @discardableResult
    private func refreshScene(_ core: HarmonicHelixExperienceCore) throws -> HelixSceneSnapshot {
        let shown = Self.shown(core)
        let tier: Int = Self.drawTier(core)
        if interactionLevelID != shown.level.id || canvas == nil {
            let base: HelixSceneSnapshot = try snapshot(shown.level, steps: shown.state.steps, tier: tier)
            let interaction: HarmonicHelixInteraction = HarmonicHelixInteraction(level: shown.level, snapshot: base)
            canvas = interaction
            // Set before the swap: the old view's cancelled gesture is delivered back into this method.
            interactionLevelID = shown.level.id
            inputHost.install(HarmonicHelixInputView(interaction: interaction) {
                [weak self] (output: HelixInteractionOutput) in
                self?.deliver(output, from: .panel)
            }, cancel: { (old: UIView) in (old as? HarmonicHelixInputView)?.cancelGesture() })
            activeSource = .canvas
            slot.drawnOrbit = nil
            clearHint()
        }
        let steps: [Int] = shown.watching ? shown.state.steps
            : (activeInteraction?.previewSteps(shown.state) ?? shown.state.steps)
        let made: HelixSceneSnapshot = try snapshot(shown.level, steps: steps, tier: tier)
        let key: HarmonicHelixSnapshotKey = HarmonicHelixSnapshotKey(levelID: shown.level.id, steps: steps, tier: tier)
        currentSnapshot = made
        currentKey = key
        inputView?.update(snapshot: made, state: shown.state, tick: shown.state.lastTick)
        return made
    }

    /// The comfort settings of `settings` under this presenter's switches and the system flags.
    private func comfort(_ settings: HelixGuideSettings) -> HelixComfort {
        HelixComfort(settings: settings, shellReduceFlashing: reduceFlashing ? .on : .off,
                     shellReduceMotion: reduceMotion ? .on : .off, system: systemFlags())
    }

    // MARK: ExperiencePresenter: GPU

    /// Compiles the three lit programs through the registry's cache and sets the effect scene up when a snapshot is
    /// already known. A program that fails is recorded in ``warmFailure``; the drawing then takes its unlit fallback.
    func setup(_ context: RenderContext) throws {
        warm.warm(Self.warmSources, registry: context.resources)
        if try !slot.setUpAgain(context), let snapshot = currentSnapshot, let core = latestCore {
            _ = try makeEffect(snapshot, tier: Self.drawTier(core), context: context)
        }
    }

    /// The three lit programs warmed by `setup`, in order matte, spiral, ring: the shared vertex shader and the part
    /// class's expanded fragment, named "<part class>" in ``warmFailure``. Cost: O(1) until called.
    private static var warmSources: [(name: String, source: () throws -> LitProgramSource)] {
        [HelixPartClass.matte, .spiral, .ring].map { (partClass: HelixPartClass) in
            (name: "\(partClass)", source: { () throws -> LitProgramSource in
                try LitProgramSource(vertex: HarmonicHelixShaders.vertex,
                                     fragment: HarmonicHelixShaders.expandedFragment(partClass: partClass),
                                     vertexName: HarmonicHelixShaders.vertexName,
                                     fragmentName: HarmonicHelixShaders.fragmentName(partClass: partClass))
            })
        }
    }

    /// Follows the new drawable size.
    func resize(_ context: RenderContext) {
        slot.resize(context)
    }

    /// The effect scene around a new lit drawing of `snapshot` at `tier`'s look, set up on `context`.
    private func makeEffect(_ snapshot: HelixSceneSnapshot, tier: Int,
                            context: RenderContext) throws -> EffectScene {
        try slot.install(key: currentKey, tier: tier, context: context) {
            HarmonicHelixPresentation.scene(snapshot: snapshot, look: HelixLookTable.standard.tiers[tier], camera: nil,
                                            reduceFlashing: reduceFlashing)
        }
    }

    /// The lit drawing inside the effect scene, nil without one.
    var drawing: HarmonicHelixLitDrawing? { slot.drawing }

    /// Draws the shown play of `core` at the core's tier (see the file header).
    func draw(_ core: HarmonicHelixExperienceCore, tier: Int, context: RenderContext, frame: FrameInfo) throws {
        follow(core)
        let snapshot: HelixSceneSnapshot = try refreshScene(core)
        let drawTier: Int = Self.drawTier(core)
        let scene: EffectScene = try slot.effect ?? makeEffect(snapshot, tier: drawTier, context: context)
        guard let lit = HarmonicHelixPresentation.litDrawing(of: scene) else { return }
        if slot.drawnKey != currentKey {
            lit.update(snapshot: snapshot)
            slot.drawnKey = currentKey
        }
        if slot.drawnTier != drawTier {
            HarmonicHelixPresentation.apply(HelixLookTable.standard.tiers[drawTier], reduceFlashing: reduceFlashing,
                                            to: scene)
            slot.drawnTier = drawTier
        }
        if let canvas, slot.drawnOrbit != canvas.orbit {
            lit.camera = canvas.camera
            slot.drawnOrbit = canvas.orbit
        }
        let shown = Self.shown(core)
        var spiral: Int?
        if !shown.watching, let selection = activeInteraction?.selection,
           shown.level.dials.indices.contains(selection) {
            spiral = shown.level.dials[selection].spiral
        }
        lit.setHighlight(spiral: spiral, factor: HelixInputSettings.standard.highlightRim)
        lit.setClues(level: shown.level, on: comfort(core.settings).clues)
        lastCelebration = celebrationFactor(shown.state, time: frame.time)
        lit.setCelebration(factor: lastCelebration)
        advanceGestureClocks()
        try scene.render(context, frame: frame)
    }

    /// The celebration glow of `state` at frame time `time`: 1 unless solved; from the first frame that shows a solve,
    /// the shared `GuideCelebrationClock` (the reduced ramp under Reduce Motion or Reduce Flashing).
    private func celebrationFactor(_ state: HarmonicHelixState, time: Double) -> Double {
        celebration.factor(solved: state.status == .solved, fingerprint: state.fingerprint, time: time,
                           reduced: reduceMotion || reduceFlashing)
    }

    /// Advances both interactions' gesture timeouts to the event clock.
    private func advanceGestureClocks() {
        let now: Double = eventClock()
        guard now.isFinite else { return }
        inputView?.time(now: now)
        if let output = canvas?.time(now: now), !Self.isQuiet(output) { deliver(output, from: .canvas) }
    }

    /// Tears the effect scene and the lit drawing down (every buffer, program and target), releases the warmed
    /// programs and drops the drawing.
    func teardown(_ context: RenderContext) {
        slot.teardown(context)
        warm.release(context.resources)
    }

    /// Releases the drawing's meshes (rebuilt from the snapshot on the next frame) and drops the kept snapshots of
    /// every tier but the shown one.
    func shedCaches() {
        slot.shed()
        snapshots.keepOnly(tier: currentKey?.tier)
    }

    /// The probes of a drawn frame: exactly `HarmonicHelixFrameProbes.probes` (the backdrop corners, `dark`: the lit
    /// drawing clears black at every tier and the framing camera keeps every part away from the corners); none
    /// before the effect scene exists (before setup or the first frame) or while the lit drawing falls back, as
    /// Starlight Surveyors' probes. They do not depend on pixels read back or on the core's values.
    func probes(_ core: HarmonicHelixExperienceCore) -> [FrameProbe] {
        guard slot.probesAllowed else { return [] }
        return HarmonicHelixFrameProbes.probes
    }

    // MARK: State in words

    /// Takes `core` in: the level list, the tutorial step and the hint follow it.
    private func follow(_ core: HarmonicHelixExperienceCore) {
        latestCore = core
        tutorial.follow(core.progress)
        levelListView.follow(core.progress)
        let kept: String? = hints.key
        hints.follow(current: Self.shown(core).state.fingerprint)
        if kept != nil, hints.key == nil { hintLevel = 0 }
    }

    /// The state in words: the level ("Harmonic Helix, level 1 of 100, hh-001"), watching, every dial's step, the
    /// moves, the outcome and the status sentence, then the tutorial instruction and the last message. Also refreshes
    /// the panel and the guide.
    func describe(_ core: HarmonicHelixExperienceCore) -> String {
        follow(core)
        _ = try? refreshScene(core)
        let shown = Self.shown(core)
        let number: Int = Self.levelNumber(core.levelID) ?? 0
        var rows: [HarmonicHelixDialRow] = []
        let controls: [ObjectControl] = activeInteraction?.controls(state: shown.state).controls ?? []
        for (index, dial) in shown.level.dials.enumerated() {
            let control: ObjectControl? = controls.first { (item: ObjectControl) -> Bool in item.id == index }
            let step: Int = shown.state.steps.indices.contains(index) ? shown.state.steps[index] : dial.start
            rows.append(HarmonicHelixDialRow(id: index, label: control?.label ?? "Dial \(index + 1)",
                                             value: control?.value ?? "step \(step + 1) of \(dial.steps)",
                                             start: dial.start))
        }
        let sentence: String = HarmonicHelixCore.HelixFeedback.sentence(for: shown.state.status)
        mirror.status.levelNumber = number
        mirror.status.levelText = "Level \(number) of \(Self.levelCount)"
        mirror.status.movesText = "Moves \(shown.state.movesSpent) of \(shown.level.budget)"
        mirror.status.statusText = sentence.isEmpty ? "Playing" : sentence
        mirror.status.message = message
        mirror.status.watchText = core.watchText
        mirror.status.hasKept = core.keptSolution(level: core.levelID) != nil
        mirror.status.tutorialOn = core.settings.tutorial
        mirror.status.clues = PuzzleCoreParts.cluesIndex(core.settings.clues)
        if mirror.dials != rows { mirror.dials = rows }
        let instruction: String? = tutorial.instruction(levelID: core.levelID, enabled: core.settings.tutorial)
        var text: String = "Harmonic Helix, level \(number) of \(Self.levelCount), \(core.levelID). "
        if let watch = core.watchText, let watching = core.watchState {
            text += "Watching the kept solution of \(watching.level), \(watch). "
        }
        for row in rows { text += "\(row.label): \(row.value). " }
        let outcome: String = PuzzleCoreParts.outcomeText(core.outcome)
        text += "Moves \(shown.state.movesSpent) of \(shown.level.budget). Outcome: \(outcome)."
        if !sentence.isEmpty { text += " " + sentence }
        if let instruction { text += " Tutorial: " + instruction }
        if let hintText { text += " Hint: " + hintText }
        if let message { text += " " + message }
        mirror.status.summary = text
        showGuide(core)
        return text
    }

    /// Shows the guide: the feedback (the last message, the hint, the watching text or the status sentence), over
    /// the idea card and the tutorial instruction, with the hint level (the shared `PuzzleGuideText`, no note).
    private func showGuide(_ core: HarmonicHelixExperienceCore) {
        let enabled: Bool = core.settings.tutorial
        let instruction: String? = tutorial.instruction(levelID: core.levelID, enabled: enabled)
        let card: String? = tutorial.card(levelID: core.levelID, progress: core.progress, enabled: enabled)
        let status: String = HarmonicHelixCore.HelixFeedback.sentence(for: Self.shown(core).state.status)
        PuzzleGuideText.show(on: guideView, tutorial: instruction, card: card, status: status, message: message,
                             hint: hintText, watch: core.watchText, hintLevel: hintLevel)
    }

    // MARK: Controls

    /// The panel: the native buttons (sent through ``send(_:_:port:)``), the guide, the input view and the level
    /// list, each UIKit view wrapped with the shared `HostedUIView`.
    func makeControls(_ port: ExperienceActionPort) -> AnyView {
        self.port = port
        return AnyView(HarmonicHelixControls(port: port, mirror: mirror, guideView: guideView, inputHost: inputHost,
                                             levelListView: levelListView,
                                             sendAction: { [weak self] (control: String, values: [Double]) in
                                                 self?.send(control, values, port: port)
                                             }))
    }

    /// Canvas gestures turn dials.
    var gestureActions: Set<String> { ["dial.turn"] }

    /// The native controls send every declared control.
    var nativeActions: Set<String> { Set(Core.actionIDs) }

    /// Routes a canvas touch through the canvas interaction with the shown snapshot and the view size in points.
    /// Nothing happens before the first core.
    func pointer(_ event: PointerEvent, viewSize: Vec2, port: ExperienceActionPort) {
        self.port = port
        guard let core = latestCore, let snapshot = currentSnapshot else { return }
        let state: HarmonicHelixState = Self.shown(core).state
        guard let output = canvas?.handle(event, viewport: viewSize, snapshot: snapshot, state: state,
                                          tick: state.lastTick) else { return }
        deliver(output, from: .canvas)
    }

    /// Forgets every touch in progress: nothing is sent and no turn stays pending.
    func cancelPointers() {
        _ = canvas?.cancel()
        inputView?.cancelGesture()
        if let core = latestCore { _ = try? refreshScene(core) }
    }

    /// Whether `output` carries no action, camera change or feedback.
    private static func isQuiet(_ output: HelixInteractionOutput) -> Bool {
        output.actions.isEmpty && !output.cameraChanged && output.feedback.isEmpty
    }

    /// Handles one interaction output from `source`: a pending turn clears the other source's, the source becomes
    /// the active one when it selects or previews, every action is sent, every piece of feedback is shown.
    func deliver(_ output: HelixInteractionOutput, from source: PuzzleInputSource) {
        if output.pending != nil, let core = latestCore {
            let state: HarmonicHelixState = Self.shown(core).state
            switch source {
            case .canvas: inputView?.perform(.clearPending)
            case .panel: _ = canvas?.handle(.clearPending, state: state, tick: state.lastTick)
            }
        }
        if output.pending != nil || output.selection != nil { activeSource = source }
        present(output.feedback)
        // The shared move loop (R03-G06-10 Q4): the port is read before every move, a refused one is explained.
        PuzzleMessenger.sendMoves(
            output.actions, port: port,
            control: { (move: HarmonicHelixAction) in Self.control(for: move) },
            send: { (control: String, values: [Double], held: ExperienceActionPort) -> ActionResult in
                self.send(control, values, port: held, explainPlayRefusal: false)
            },
            refused: { (result: ActionResult, move: HarmonicHelixAction) in
                if let feedback = self.rejection(result, move: move, source: source) {
                    self.present(feedback.feedback)
                }
            })
        if let core = latestCore {
            _ = try? refreshScene(core)
            showGuide(core)
        }
    }

    /// The interaction's feedback for a refused play action: the refused play is copied from the latest core and
    /// asked once more, which gives the typed refusal. Nil for a refusal that is not the play's.
    private func rejection(_ result: ActionResult, move: HarmonicHelixAction,
                           source: PuzzleInputSource) -> HelixInteractionOutput? {
        guard case .rejected(.rule(let code)) = result, let core = latestCore, core.watchState == nil,
              code.hasPrefix(HarmonicHelixExperienceRule.prefix) else { return nil }
        var copy: HarmonicHelixPlay = core.play
        guard case .failure(let refused) = copy.apply(move) else { return nil }
        let interaction: HarmonicHelixInteraction? = source == .panel ? inputView?.interaction : canvas
        return interaction?.rejected(refused, action: move, state: core.playState)
    }

    /// Shows the announcements of `feedback` and logs the cue presentations.
    private func present(_ feedback: [HarmonicHelixScene.HelixFeedback]) {
        let settings: HelixGuideSettings = latestCore?.settings ?? .standard
        for item in feedback {
            switch item {
            case .cue(let cue, dial: _):
                cues.append(HelixCelebration.cue(cue, comfort: comfort(settings)))
            case .announce(let text):
                say(text)
            }
        }
    }

    /// Shows and announces `text` as the message (the shared `PuzzleMessenger`).
    private func say(_ text: String) {
        messenger.say(text)
    }

    /// Sends `control` with `values`; an accepted action clears the message and advances the tutorial, a refusal is
    /// shown in words (a play rule's refusal only when `explainPlayRefusal`: an interaction's action is explained by
    /// the interaction's own feedback instead).
    @discardableResult
    func send(_ control: String, _ values: [Double], port: ExperienceActionPort,
              explainPlayRefusal: Bool = true) -> ActionResult {
        self.port = port
        return messenger.send(control, values, port: port,
                              accepted: { (sent: String) in self.advanceTutorial(after: sent) },
                              refusal: { (result: ActionResult) -> String? in
                                  self.refusalText(result, control: control, values: values,
                                                   explainPlayRefusal: explainPlayRefusal)
                              })
    }

    /// The words of a refusal that the play's own feedback does not cover; nil for a play rule's refusal.
    private func refusalText(_ result: ActionResult, control: String, values: [Double],
                             explainPlayRefusal: Bool) -> String? {
        guard case .rejected(let rejection) = result else { return nil }
        guard case .rule(let code) = rejection else { return "That action is not possible now." }
        switch code {
        case HarmonicHelixExperienceRule.locked:
            if let core = latestCore, let value = values.first, value.isFinite,
               case .failure(let refusal) = core.progress.open(Self.levelID(Int(value))) {
                return refusal.text
            }
            return "That level is locked."
        case HarmonicHelixExperienceRule.noSolution: return "There is no kept solution to watch."
        case HarmonicHelixExperienceRule.watchEnd: return "The kept solution has no more steps."
        case HarmonicHelixExperienceRule.watching: return "Stop watching first."
        case HarmonicHelixExperienceRule.notWhole: return "That move is not possible."
        default:
            // A play rule's refusal is announced by the interaction's feedback when it came from one; a panel button
            // gets the same words here.
            if control.hasPrefix("dial.") || control.hasPrefix("play.") {
                guard explainPlayRefusal else { return nil }
                return latestCore.map { (core: HarmonicHelixExperienceCore) -> String in
                    Self.playRefusalText(code, status: core.playState.status)
                }
            }
            return "That action is not possible now."
        }
    }

    /// The words of a play rule refusal code `r03-g01.<reason>`.
    static func playRefusalText(_ code: String, status: HelixStatus) -> String {
        let raw: String = String(code.dropFirst(HarmonicHelixExperienceRule.prefix.count))
        switch RejectReason(rawValue: raw) {
        case .budgetExhausted?: return "No moves left \u{2014} undo or restart"
        case .levelEnded?:
            if case .failed = status { return GuideSentences.outOfMoves }
            return "Solved \u{2014} undo or restart to keep playing"
        case .nothingToUndo?: return "Nothing to undo"
        case .nothingToRedo?: return "Nothing to redo"
        default: return "That move is not possible"
        }
    }

    /// The catalog id of level `number`: "hh-" and three digits.
    static func levelID(_ number: Int) -> String {
        let digits: String = String(number)
        return "hh-" + String(repeating: "0", count: max(0, 3 - digits.count)) + digits
    }

    // MARK: Tutorial and hints

    /// The move controls that complete the tutorial's step 0: a turn or a set.
    static let tutorialMoves: Set<String> = ["dial.turn", "dial.set"]

    /// The tutorial's events (research D4 of R03-G01-07): a turn or set completes step 0; a solve of hh-001 step 1;
    /// a solve of hh-002 step 2 (the shared `GuideTutorialSteps`, R03-G05-10 P7, through `GuideTutorialState`,
    /// R03-G06-10 Q1).
    private func advanceTutorial(after control: String) {
        guard let core = latestCore else { return }
        tutorial.advance(after: control, solved: core.playState.status == .solved, levelID: core.levelID)
    }

    /// The guide's acknowledge button: hides the idea card shown, else acknowledges the tutorial's last step.
    func acknowledge() {
        guard let core = latestCore else { return }
        if tutorial.acknowledge(levelID: core.levelID, progress: core.progress,
                                enabled: core.settings.tutorial) == .nothing {
            say(GuideSentences.nothingToAcknowledge)
            return
        }
        showGuide(core)
    }

    /// The guide's hint button: the next hint level (at most 3) of the shown play, searched off the main actor.
    func requestHint() {
        guard let core = latestCore, core.watchState == nil else { return }
        let play: HarmonicHelixPlay = core.play
        let fingerprint: String = play.state.fingerprint
        hintLevel = min(hintLevel + 1, HarmonicHelixGuideView.maximumHintLevel)
        let level: Int = hintLevel
        hints.request(key: fingerprint, search: { () -> String in
            HarmonicHelixCore.HelixFeedback.hint(level: level, play: play).text
        }, shown: { [weak self] in
            guard let self else { return }
            if let core = self.latestCore { self.showGuide(core) }
        })
    }

    /// Hides the hint, cancels its search and resets the hint level.
    private func clearHint() {
        hints.clear()
        hintLevel = 0
    }
}

/// The control panel of Harmonic Helix: labelled buttons only (no segmented picker), each with an accessibility
/// identifier made by the port (`experience.r03-g01.harmonic-helix.<name>`), then the guide, the input view and the
/// level list.
struct HarmonicHelixControls: View {
    /// Where identifiers come from.
    let port: ExperienceActionPort
    /// What the panel shows.
    let mirror: HarmonicHelixMirror
    /// The guide view.
    let guideView: HarmonicHelixGuideView
    /// The holder of the input view.
    let inputHost: SingleViewHost
    /// The level list.
    let levelListView: HarmonicHelixLevelListView
    /// Sends a control with its values through the presenter.
    let sendAction: (String, [Double]) -> Void

    /// The panel: the shared `PuzzlePanelScaffold` (R03-G04-10 L10) with the header, then the dial rows, then
    /// Undo/Redo/Restart/Check, Previous/Next level (no Hint button), Watch solution/step/stop, Tutorial/Clues, and the
    /// guide, input view and level list tagged `guide`, `input` and `levels`; identifiers from the port; 100 levels.
    var body: some View {
        PuzzlePanelScaffold(mirror: mirror.status, identifier: { port.identifier($0) }, hasHint: false,
                            tagsHostedViews: true, levelCount: 100, send: sendAction, hint: {},
                            guide: HostedUIView(guideView), input: HostedUIView(inputHost),
                            levels: HostedUIView(levelListView)) {
            ForEach(mirror.dials) { (row: HarmonicHelixDialRow) in dialRow(row) }
        }
    }

    /// One dial: its reading element `dial-N` (label and "step s of n"), then −, + and Start.
    private func dialRow(_ dial: HarmonicHelixDialRow) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("\(dial.label): \(dial.value)")
                .accessibilityLabel(dial.label)
                .accessibilityValue(dial.value)
                .accessibilityIdentifier(port.identifier("dial-\(dial.id)"))
            row {
                button("Turn \(dial.label) down", "dial-\(dial.id)-minus", title: "\u{2212}") {
                    sendAction("dial.turn", [Double(dial.id), -1])
                }
                button("Turn \(dial.label) up", "dial-\(dial.id)-plus", title: "+") {
                    sendAction("dial.turn", [Double(dial.id), 1])
                }
                button("Set \(dial.label) to its start", "dial-\(dial.id)-start", title: "Start") {
                    sendAction("dial.set", [Double(dial.id), Double(dial.start)])
                }
            }
        }
    }

    /// A row of buttons, a column at accessibility text sizes.
    private func row<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        PuzzlePanelRow(content)
    }

    /// The shared `PuzzlePanelButton` with accessibility label `label`, identifier `name` and visible `title`
    /// (the label when nil).
    private func button(_ label: String, _ name: String, title: String? = nil,
                        action: @escaping () -> Void) -> some View {
        PuzzlePanelButton(label, identifier: port.identifier(name), title: title, action: action)
    }
}
#endif
