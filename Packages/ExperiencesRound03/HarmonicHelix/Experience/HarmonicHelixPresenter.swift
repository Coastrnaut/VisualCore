// HarmonicHelixPresenter — feature R03-G01-10 T-R03G0110-008 (agent C) (FR-R03G0110-002, 004; research R2; plan
// "Architecture and flow", "Context lifecycle"; contract specs/r03-g01-10-implementation-lock-and-device-read/
// contracts/api.md). The adapter of Harmonic Helix to the shared experience host. It adds no rule, look or shader: it
// routes the R03-G01-04 … 09 pieces.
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

/// What the controls show: the latest state the presenter described.
@MainActor
@Observable
final class HarmonicHelixMirror {
    /// The open level's number, 1 … 100.
    var levelNumber: Int = 1
    /// "Level n of 100".
    var levelText: String = ""
    /// "Moves m of b".
    var movesText: String = ""
    /// The status sentence of the shown play ("Playing" while it has nothing to report).
    var statusText: String = ""
    /// The last refusal or announcement in words, nil after an accepted action.
    var message: String?
    /// "Step p of n" while watching, else nil.
    var watchText: String?
    /// Whether the open level has a kept solution to watch.
    var hasKept: Bool = false
    /// Whether the tutorial is on.
    var tutorialOn: Bool = true
    /// The clue setting: 0 system, 1 on, 2 off.
    var clues: Int = 0
    /// The dial rows of the shown level.
    var dials: [HarmonicHelixDialRow] = []
    /// The spoken summary.
    var summary: String = ""
}

/// Where an interaction output came from.
enum HarmonicHelixInputSource: Equatable {
    /// A canvas touch (the presenter's interaction).
    case canvas
    /// The panel's input view (keys, VoiceOver, Switch Control).
    case panel
}

/// The key of a compiled snapshot: the shown level, the shown dial steps and the tier.
struct HarmonicHelixSnapshotKey: Equatable {
    /// The level id.
    let levelID: String
    /// The dial steps drawn.
    let steps: [Int]
    /// The quality tier, 0 … 3.
    let tier: Int
}

/// A container that shows one input view at a time, pinned to its bounds; the presenter swaps it per level.
@MainActor
final class HarmonicHelixInputHost: UIView {
    /// The input view shown, nil before the first level.
    private(set) var helixInputView: HarmonicHelixInputView?

    /// An empty host. Cost: O(1).
    init() {
        super.init(frame: .zero)
        isAccessibilityElement = false
        backgroundColor = .clear
        accessibilityIdentifier = "hh.input.host"
    }

    /// Not supported: the view is made in code only.
    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("HarmonicHelixInputHost is made in code only")
    }

    /// Shows `view` in place of the previous input view, whose gesture is cancelled first.
    func install(_ view: HarmonicHelixInputView) {
        if let old = helixInputView {
            old.cancelGesture()
            old.removeFromSuperview()
        }
        view.frame = bounds
        view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        addSubview(view)
        helixInputView = view
    }
}

/// Shows a UIKit view made by the presenter inside the SwiftUI panel.
struct HarmonicHelixHostedView: UIViewRepresentable {
    /// The view shown; the presenter owns it.
    let view: UIView

    /// Returns the presenter's view.
    func makeUIView(context: Context) -> UIView { view }

    /// Nothing to update: the presenter updates its views itself.
    func updateUIView(_ uiView: UIView, context: Context) {}
}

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
    /// The holder of the panel's input view.
    let inputHost: HarmonicHelixInputHost = HarmonicHelixInputHost()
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
    private(set) var activeSource: HarmonicHelixInputSource = .canvas
    /// The latest core seen.
    private(set) var latestCore: HarmonicHelixExperienceCore?
    /// The kept snapshot per tier with its key.
    private var snapshots: [Int: (key: HarmonicHelixSnapshotKey, snapshot: HelixSceneSnapshot)] = [:]
    /// The snapshot shown now and its key.
    private(set) var currentSnapshot: HelixSceneSnapshot?
    /// The key of ``currentSnapshot``.
    private(set) var currentKey: HarmonicHelixSnapshotKey?
    /// Scene compilations since creation (tests: a frame without a change compiles nothing).
    private(set) var compileCount: Int = 0
    /// The effect scene around the lit drawing; nil before setup and after teardown.
    private(set) var effect: EffectScene?
    /// The key the drawing holds.
    private var drawnKey: HarmonicHelixSnapshotKey?
    /// The tier whose look the drawing holds.
    private var drawnTier: Int?
    /// The orbit the drawing's camera was made from.
    private var drawnOrbit: BoundedOrbit?
    /// The programs compiled in `setup`, released in `teardown`.
    private var warmPrograms: [ShaderProgram] = []
    /// Why warming a program failed, if it did (the lit drawing then falls back on the first frame).
    private(set) var warmFailure: String?
    /// The port of the controls (set by `makeControls` and `pointer`).
    private weak var port: ExperienceActionPort?
    /// The tutorial step shown (0 turn, 1 check, 2 order, 3 free, 4 done).
    private(set) var tutorialStep: Int = 0
    /// Levels whose idea card was acknowledged.
    private var dismissedCards: Set<String> = []
    /// The last refusal or announcement, shown until the next accepted action.
    private(set) var message: String?
    /// The hint level shown (0 … 3) and its text.
    private(set) var hintLevel: Int = 0
    /// The hint sentence shown, nil without one.
    private(set) var hintText: String?
    /// The fingerprint of the play the hint belongs to.
    private var hintFingerprint: String?
    /// The hint search under way (off the main actor).
    private(set) var hintTask: Task<Void, Never>?
    /// The fingerprint of the solved play being celebrated and the frame time its celebration started.
    private var celebration: (fingerprint: String, start: Double?)?
    /// The celebration factor of the last frame (tests).
    private(set) var lastCelebration: Double = 1
    /// The presentations of the refusal cues, oldest first, at most ``cueLogLimit`` (tests and diagnostics).
    private(set) var cueLog: [HelixCuePresentation] = []
    /// The progress the level list shows.
    private var listedProgress: HelixProgress = .fresh

    /// A presenter with the given accessibility settings.
    init(reduceMotion: Bool, reduceFlashing: Bool) {
        self.reduceMotion = reduceMotion
        self.reduceFlashing = reduceFlashing
        guideView.onAcknowledge = { [weak self] in self?.acknowledge() }
        guideView.onHint = { [weak self] in self?.requestHint() }
        levelListView.onOpen = { [weak self] (id: String) in
            guard let self, let port = self.port, let number = Self.levelNumber(id) else { return }
            self.send("level.open", [Double(number)], port: port)
        }
        levelListView.onRefused = { [weak self] (refusal: HelixOpenRefusal) in
            self?.say(refusal.text)
        }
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

    /// The outcome in words: "solved", "failed" or "not solved yet".
    static func outcomeText(_ core: HarmonicHelixExperienceCore) -> String {
        switch core.outcome?.code {
        case HarmonicHelixExperienceCore.solvedCode?: "solved"
        case HarmonicHelixExperienceCore.failedCode?: "failed"
        default: "not solved yet"
        }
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

    // MARK: Scene

    /// The snapshot of `level` at `steps` and `tier`: the kept one of that tier when its key matches, else compiled.
    private func snapshot(_ level: HarmonicHelixLevel, steps: [Int], tier: Int) throws -> HelixSceneSnapshot {
        let key: HarmonicHelixSnapshotKey = HarmonicHelixSnapshotKey(levelID: level.id, steps: steps, tier: tier)
        if let kept = snapshots[tier], kept.key == key { return kept.snapshot }
        let made: HelixSceneSnapshot = try HarmonicHelixSceneCompiler.compile(level, steps: steps,
                                                                              spinTick: Self.spinTick, tier: tier)
        compileCount += 1
        snapshots[tier] = (key: key, snapshot: made)
        return made
    }

    /// The interaction that last selected or previewed: the panel's input view's or the canvas'.
    private var activeInteraction: HarmonicHelixInteraction? {
        if activeSource == .panel, let view = inputHost.helixInputView { return view.interaction }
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
            })
            activeSource = .canvas
            drawnOrbit = nil
            clearHint()
        }
        let steps: [Int] = shown.watching ? shown.state.steps
            : (activeInteraction?.previewSteps(shown.state) ?? shown.state.steps)
        let made: HelixSceneSnapshot = try snapshot(shown.level, steps: steps, tier: tier)
        let key: HarmonicHelixSnapshotKey = HarmonicHelixSnapshotKey(levelID: shown.level.id, steps: steps, tier: tier)
        currentSnapshot = made
        currentKey = key
        inputHost.helixInputView?.update(snapshot: made, state: shown.state, tick: shown.state.lastTick)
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
        releaseWarmPrograms(context.resources)
        warmFailure = nil
        for partClass in [HelixPartClass.matte, .spiral, .ring] {
            do {
                let fragment: String = try HarmonicHelixShaders.expandedFragment(partClass: partClass)
                let program: ShaderProgram = try context.resources.program(
                    vertex: HarmonicHelixShaders.vertex, fragment: fragment,
                    vertexName: HarmonicHelixShaders.vertexName,
                    fragmentName: HarmonicHelixShaders.fragmentName(partClass: partClass))
                warmPrograms.append(program)
            } catch {
                warmFailure = "\(partClass): \(error)"
            }
        }
        if let effect {
            try effect.setup(context)
        } else if let snapshot = currentSnapshot, let core = latestCore {
            _ = try makeEffect(snapshot, tier: Self.drawTier(core), context: context)
        }
    }

    /// Follows the new drawable size.
    func resize(_ context: RenderContext) {
        effect?.resize(context)
    }

    /// The effect scene around a new lit drawing of `snapshot` at `tier`'s look, set up on `context`.
    private func makeEffect(_ snapshot: HelixSceneSnapshot, tier: Int,
                            context: RenderContext) throws -> EffectScene {
        let look: HelixLook = HelixLookTable.standard.tiers[tier]
        let made: EffectScene = HarmonicHelixPresentation.scene(snapshot: snapshot, look: look, camera: nil,
                                                                reduceFlashing: reduceFlashing)
        try made.setup(context)
        effect = made
        drawnKey = currentKey
        drawnTier = tier
        drawnOrbit = nil
        return made
    }

    /// The lit drawing inside the effect scene, nil without one.
    var drawing: HarmonicHelixLitDrawing? {
        guard let effect else { return nil }
        return HarmonicHelixPresentation.litDrawing(of: effect)
    }

    /// Draws the shown play of `core` at the core's tier (see the file header).
    func draw(_ core: HarmonicHelixExperienceCore, tier: Int, context: RenderContext, frame: FrameInfo) throws {
        follow(core)
        let snapshot: HelixSceneSnapshot = try refreshScene(core)
        let drawTier: Int = Self.drawTier(core)
        let scene: EffectScene = try effect ?? makeEffect(snapshot, tier: drawTier, context: context)
        guard let lit = HarmonicHelixPresentation.litDrawing(of: scene) else { return }
        if drawnKey != currentKey {
            lit.update(snapshot: snapshot)
            drawnKey = currentKey
        }
        if drawnTier != drawTier {
            HarmonicHelixPresentation.apply(HelixLookTable.standard.tiers[drawTier], reduceFlashing: reduceFlashing,
                                            to: scene)
            drawnTier = drawTier
        }
        if let canvas, drawnOrbit != canvas.orbit {
            lit.camera = canvas.camera
            drawnOrbit = canvas.orbit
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
    /// `HelixCelebration.glowFactor` (the reduced ramp under Reduce Motion or Reduce Flashing).
    private func celebrationFactor(_ state: HarmonicHelixState, time: Double) -> Double {
        guard state.status == .solved else {
            celebration = nil
            return 1
        }
        let now: Double = time.isFinite ? max(0, time) : 0
        let fingerprint: String = state.fingerprint
        if celebration?.fingerprint != fingerprint { celebration = (fingerprint: fingerprint, start: now) }
        let start: Double = celebration?.start ?? now
        return HelixCelebration.glowFactor(t: now - start, reduced: reduceMotion || reduceFlashing)
    }

    /// Advances both interactions' gesture timeouts to the event clock.
    private func advanceGestureClocks() {
        let now: Double = eventClock()
        guard now.isFinite else { return }
        inputHost.helixInputView?.time(now: now)
        if let output = canvas?.time(now: now), !Self.isQuiet(output) { deliver(output, from: .canvas) }
    }

    /// Tears the effect scene and the lit drawing down (every buffer, program and target), releases the warmed
    /// programs and drops the drawing.
    func teardown(_ context: RenderContext) {
        effect?.teardown(context)
        effect = nil
        drawnKey = nil
        drawnTier = nil
        drawnOrbit = nil
        releaseWarmPrograms(context.resources)
    }

    /// Releases the warmed programs (a program the drawing already released is skipped by the registry).
    private func releaseWarmPrograms(_ registry: ResourceRegistry) {
        for program in warmPrograms { registry.release(program) }
        warmPrograms = []
    }

    /// Releases the drawing's meshes (rebuilt from the snapshot on the next frame) and drops the kept snapshots of
    /// every tier but the shown one.
    func shedCaches() {
        drawing?.releaseGPU()
        let tier: Int? = currentKey?.tier
        for key in Array(snapshots.keys) where key != tier { snapshots[key] = nil }
    }

    /// The probes of a drawn frame: exactly `HarmonicHelixFrameProbes.probes` (the backdrop corners, `dark`: the lit
    /// drawing clears black at every tier and the framing camera keeps every part away from the corners); none
    /// before the effect scene exists (before setup or the first frame) or while the lit drawing falls back, as
    /// Starlight Surveyors' probes. They do not depend on pixels read back or on the core's values.
    func probes(_ core: HarmonicHelixExperienceCore) -> [FrameProbe] {
        guard let lit = drawing, lit.fallbackReason == nil else { return [] }
        return HarmonicHelixFrameProbes.probes
    }

    // MARK: State in words

    /// Takes `core` in: the level list, the tutorial step and the hint follow it.
    private func follow(_ core: HarmonicHelixExperienceCore) {
        latestCore = core
        tutorialStep = max(tutorialStep, core.progress.tutorialStep)
        if listedProgress != core.progress {
            listedProgress = core.progress
            levelListView.update(HelixLevelList(progress: core.progress), progress: core.progress)
        }
        if hintFingerprint != nil, hintFingerprint != Self.shown(core).state.fingerprint { clearHint() }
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
        mirror.levelNumber = number
        mirror.levelText = "Level \(number) of \(Self.levelCount)"
        mirror.movesText = "Moves \(shown.state.movesSpent) of \(shown.level.budget)"
        mirror.statusText = sentence.isEmpty ? "Playing" : sentence
        mirror.message = message
        mirror.watchText = core.watchText
        mirror.hasKept = core.keptSolution(level: core.levelID) != nil
        mirror.tutorialOn = core.settings.tutorial
        switch core.settings.clues {
        case .on: mirror.clues = 1
        case .off: mirror.clues = 2
        default: mirror.clues = 0
        }
        if mirror.dials != rows { mirror.dials = rows }
        let instruction: String? = HelixTutorial.instruction(progress: HelixTutorial.restore(step: tutorialStep),
                                                             levelID: core.levelID, enabled: core.settings.tutorial)
        var text: String = "Harmonic Helix, level \(number) of \(Self.levelCount), \(core.levelID). "
        if let watch = core.watchText, let watching = core.watchState {
            text += "Watching the kept solution of \(watching.level), \(watch). "
        }
        for row in rows { text += "\(row.label): \(row.value). " }
        text += "Moves \(shown.state.movesSpent) of \(shown.level.budget). Outcome: \(Self.outcomeText(core))."
        if !sentence.isEmpty { text += " " + sentence }
        if let instruction { text += " Tutorial: " + instruction }
        if let hintText { text += " Hint: " + hintText }
        if let message { text += " " + message }
        mirror.summary = text
        showGuide(core)
        return text
    }

    /// Shows the guide: the feedback (the last message, the hint, the watching text or the status sentence), over
    /// the idea card and the tutorial instruction.
    private func showGuide(_ core: HarmonicHelixExperienceCore) {
        let enabled: Bool = core.settings.tutorial
        let instruction: String? = HelixTutorial.instruction(progress: HelixTutorial.restore(step: tutorialStep),
                                                             levelID: core.levelID, enabled: enabled)
        var card: String?
        if !dismissedCards.contains(core.levelID) {
            card = HelixTutorial.ideaCard(levelID: core.levelID, progress: core.progress, enabled: enabled)
        }
        let status: String = HarmonicHelixCore.HelixFeedback.sentence(for: Self.shown(core).state.status)
        let feedback: String = message ?? hintText ?? core.watchText ?? status
        guideView.hintLevel = hintLevel
        guideView.show(instruction: instruction, card: card, feedback: feedback)
    }

    // MARK: Controls

    /// The panel: the native buttons (sent through ``send(_:_:port:)``), the guide, the input view and the level
    /// list, each UIKit view wrapped with `UIViewRepresentable`.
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
        inputHost.helixInputView?.cancelGesture()
        if let core = latestCore { _ = try? refreshScene(core) }
    }

    /// Whether `output` carries no action, camera change or feedback.
    private static func isQuiet(_ output: HelixInteractionOutput) -> Bool {
        output.actions.isEmpty && !output.cameraChanged && output.feedback.isEmpty
    }

    /// Handles one interaction output from `source`: a pending turn clears the other source's, the source becomes
    /// the active one when it selects or previews, every action is sent, every piece of feedback is shown.
    func deliver(_ output: HelixInteractionOutput, from source: HarmonicHelixInputSource) {
        if output.pending != nil, let core = latestCore {
            let state: HarmonicHelixState = Self.shown(core).state
            switch source {
            case .canvas: inputHost.helixInputView?.perform(.clearPending)
            case .panel: _ = canvas?.handle(.clearPending, state: state, tick: state.lastTick)
            }
        }
        if output.pending != nil || output.selection != nil { activeSource = source }
        present(output.feedback)
        for move in output.actions {
            guard let port else { break }
            let sent = Self.control(for: move)
            let result: ActionResult = send(sent.control, sent.values, port: port, explainPlayRefusal: false)
            if !result.isAccepted, let feedback = rejection(result, move: move, source: source) {
                present(feedback.feedback)
            }
        }
        if let core = latestCore {
            _ = try? refreshScene(core)
            showGuide(core)
        }
    }

    /// The interaction's feedback for a refused play action: the refused play is copied from the latest core and
    /// asked once more, which gives the typed refusal. Nil for a refusal that is not the play's.
    private func rejection(_ result: ActionResult, move: HarmonicHelixAction,
                           source: HarmonicHelixInputSource) -> HelixInteractionOutput? {
        guard case .rejected(.rule(let code)) = result, let core = latestCore, core.watchState == nil,
              code.hasPrefix(HarmonicHelixExperienceRule.prefix) else { return nil }
        var copy: HarmonicHelixPlay = core.play
        guard case .failure(let refused) = copy.apply(move) else { return nil }
        let interaction: HarmonicHelixInteraction? = source == .panel ? inputHost.helixInputView?.interaction : canvas
        return interaction?.rejected(refused, action: move, state: core.playState)
    }

    /// Shows the announcements of `feedback` and logs the cue presentations.
    private func present(_ feedback: [HarmonicHelixScene.HelixFeedback]) {
        let settings: HelixGuideSettings = latestCore?.settings ?? .standard
        for item in feedback {
            switch item {
            case .cue(let cue, dial: _):
                cueLog.append(HelixCelebration.cue(cue, comfort: comfort(settings)))
                if cueLog.count > Self.cueLogLimit { cueLog.removeFirst(cueLog.count - Self.cueLogLimit) }
            case .announce(let text):
                say(text)
            }
        }
    }

    /// Shows and announces `text` as the message.
    private func say(_ text: String) {
        message = text
        mirror.message = text
        if let core = latestCore { showGuide(core) }
        guideView.announce(text)
    }

    /// Sends `control` with `values`; an accepted action clears the message and advances the tutorial, a refusal is
    /// shown in words (a play rule's refusal only when `explainPlayRefusal`: an interaction's action is explained by
    /// the interaction's own feedback instead).
    @discardableResult
    func send(_ control: String, _ values: [Double], port: ExperienceActionPort,
              explainPlayRefusal: Bool = true) -> ActionResult {
        self.port = port
        message = nil
        mirror.message = nil
        let result: ActionResult = port.send(control, values)
        if result.isAccepted {
            advanceTutorial(after: control)
        } else if let text = refusalText(result, control: control, values: values,
                                         explainPlayRefusal: explainPlayRefusal) {
            say(text)
        }
        if let core = latestCore { showGuide(core) }
        return result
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
            if case .failed = status { return "Out of moves \u{2014} undo or restart to keep playing" }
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

    /// The tutorial's events (research D4 of R03-G01-07): a turn or set completes step 0; a solve of hh-001 step 1;
    /// a solve of hh-002 step 2.
    private func advanceTutorial(after control: String) {
        guard let core = latestCore else { return }
        if (control == "dial.turn" || control == "dial.set"), tutorialStep == 0 { tutorialStep = 1 }
        if control == "play.commit", core.playState.status == .solved {
            if core.levelID == "hh-001", tutorialStep == 1 { tutorialStep = 2 }
            if core.levelID == "hh-002", tutorialStep == 2 { tutorialStep = 3 }
        }
    }

    /// The guide's acknowledge button: hides the idea card shown, else acknowledges the tutorial's last step.
    func acknowledge() {
        guard let core = latestCore else { return }
        let card: String? = HelixTutorial.ideaCard(levelID: core.levelID, progress: core.progress,
                                                   enabled: core.settings.tutorial)
        if card != nil, !dismissedCards.contains(core.levelID) {
            dismissedCards.insert(core.levelID)
        } else if tutorialStep == 3 {
            tutorialStep = 4
        } else {
            say("Nothing to acknowledge.")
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
        hintFingerprint = fingerprint
        let level: Int = hintLevel
        hintTask?.cancel()
        hintTask = Task { [weak self] in
            let hint: HelixHint = await Task.detached {
                HarmonicHelixCore.HelixFeedback.hint(level: level, play: play)
            }.value
            guard let self, !Task.isCancelled, self.hintFingerprint == fingerprint else { return }
            self.hintText = hint.text
            if let core = self.latestCore { self.showGuide(core) }
        }
    }

    /// Hides the hint and cancels its search.
    private func clearHint() {
        hintTask?.cancel()
        hintTask = nil
        hintLevel = 0
        hintText = nil
        hintFingerprint = nil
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
    let inputHost: HarmonicHelixInputHost
    /// The level list.
    let levelListView: HarmonicHelixLevelListView
    /// Sends a control with its values through the presenter.
    let sendAction: (String, [Double]) -> Void

    /// The text size: rows become columns at accessibility sizes.
    @Environment(\.dynamicTypeSize) private var typeSize

    /// The widest the panel grows.
    static let readableWidth: CGFloat = 520

    /// The panel.
    var body: some View {
        ScrollView(.vertical) {
            VStack(alignment: .leading, spacing: 8) {
                header
                ForEach(mirror.dials) { (row: HarmonicHelixDialRow) in dialRow(row) }
                row {
                    button("Undo", "undo") { sendAction("play.undo", []) }
                    button("Redo", "redo") { sendAction("play.redo", []) }
                    button("Restart", "restart") { sendAction("play.restart", []) }
                    button("Check", "commit") { sendAction("play.commit", []) }
                }
                row {
                    button("Previous level", "previous-level") {
                        sendAction("level.open", [Double(max(mirror.levelNumber - 1, 1))])
                    }
                    button("Next level", "next-level") {
                        sendAction("level.open", [Double(min(mirror.levelNumber + 1, 100))])
                    }
                }
                row {
                    button("Watch solution", "watch") { sendAction("watch.start", [Double(mirror.levelNumber)]) }
                    button("Watch step", "watch-step") { sendAction("watch.step", []) }
                    button("Stop watching", "watch-stop") { sendAction("watch.stop", []) }
                }
                row {
                    button(mirror.tutorialOn ? "Tutorial: on" : "Tutorial: off", "tutorial") {
                        sendAction("settings.tutorial", [mirror.tutorialOn ? 0 : 1])
                    }
                    button(Self.cluesTitle(mirror.clues), "clues") {
                        sendAction("settings.clues", [Double((mirror.clues + 1) % 3)])
                    }
                }
                HarmonicHelixHostedView(view: guideView)
                    .frame(minHeight: 120)
                    .accessibilityIdentifier(port.identifier("guide"))
                HarmonicHelixHostedView(view: inputHost)
                    .frame(height: 120)
                    .accessibilityIdentifier(port.identifier("input"))
                HarmonicHelixHostedView(view: levelListView)
                    .frame(height: 260)
                    .accessibilityIdentifier(port.identifier("levels"))
            }
            .padding(12)
            .frame(maxWidth: Self.readableWidth, alignment: .leading)
        }
    }

    /// The level, moves, status, watching and message lines.
    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(mirror.levelText).font(.headline)
                .accessibilityIdentifier(port.identifier("level"))
            Text(mirror.movesText)
                .accessibilityIdentifier(port.identifier("moves"))
            Text(mirror.statusText)
                .accessibilityIdentifier(port.identifier("status"))
            if let watch = mirror.watchText {
                Text(watch).accessibilityIdentifier(port.identifier("watch-position"))
            }
            if let message = mirror.message {
                Text(message).accessibilityIdentifier(port.identifier("message"))
            }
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
        let layout: AnyLayout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading,
                                                                                       spacing: 6))
            : AnyLayout(HStackLayout(spacing: 6))
        return layout { content() }
    }

    /// A bordered button with accessibility label `label`, identifier `name` and visible `title` (the label when
    /// nil).
    private func button(_ label: String, _ name: String, title: String? = nil,
                        action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title ?? label).frame(minWidth: 44, minHeight: 44)
        }
        .buttonStyle(.bordered)
        .accessibilityLabel(label)
        .accessibilityIdentifier(port.identifier(name))
    }

    /// The clue button's title for setting `clues` (0 system, 1 on, 2 off).
    static func cluesTitle(_ clues: Int) -> String {
        switch clues {
        case 1: "Clues: on"
        case 2: "Clues: off"
        default: "Clues: system"
        }
    }
}
#endif
