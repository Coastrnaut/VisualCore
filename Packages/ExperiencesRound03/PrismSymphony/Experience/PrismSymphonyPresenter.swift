// PrismSymphonyPresenter — feature R03-G03-10 T-R03G0310-009 (agent F) (FR-R03G0310-002, 004; research R7; plan
// "Architecture and flow"; contract specs/r03-g03-10-implementation-lock-and-device-read/contracts/api.md). The
// adapter of Prism Symphony to the shared experience host, on the pattern of Ripple Clockwork's presenter
// (R03-G02-10). It adds no rule, look or shader: it routes the R03-G03-04 … 09 pieces.
//
// Drawing: the shown play is the open level's play, or the watched copy while watching. Its scene is a
// `PrismSceneCache` snapshot of the shown level at the preview settings of the active interaction (the prism indices
// with the pending step applied) and tier `core.qualityTier`. The snapshot key is (shown level, prism indices,
// selection, tier); a snapshot is compiled only when the level, the indices or the tier changed (a key that differs
// only in the selection compiles nothing: the highlight is a uniform). One compiled snapshot is kept per tier, and the
// cache is made again when the shown level changes. The snapshot is drawn by `PrismSymphonyLitDrawing` inside the
// shared `EffectScene` (`PrismSymphonyPresentation.scene`) at the tier's look; a changed level or index hands the new
// snapshot over through `update(snapshot:level:settings:)` (only changed parts are rebuilt), a tier change also applies
// the look (`PrismSymphonyPresentation.apply`, uniforms and the glow graph). The camera is the canvas interaction's
// bounded orbit; the selected prism or ring is highlighted (`PrismSymphonyInputSettings.standard.highlightGain`); the
// clues follow `GuideComfort` with the ring roots of `PrismClueSet`; the beat is the frame index (research D8 of
// R03-G03-05; held at 0 under Reduce Motion by `PrismComfortMapping.beat`); a solve celebrates with
// `GuideCelebration.glowFactor(t:reduced:)`.
//
// Lifecycle: `setup` compiles the four lit programs (voice, prism, ring, link: `PrismSymphonyShaders.programSource`)
// through the registry's program cache, so the first frame finds them cached, and sets the effect scene up when a
// snapshot is already known (the shell describes the prepared core before the host exists). A lit program that fails
// is the lit drawing's own fail-closed fallback: it hands drawing to `PrismSymphonyGeometryDrawing` (the unlit
// R03-G03-04 picture) and no probe is declared then. `teardown` tears the effect scene down (every buffer, program and
// target, the fallback's too), releases the warmed programs and drops the drawing; the next `setup` or frame builds it
// again. `shedCaches` (the memory warning) releases the drawing's meshes (rebuilt from the kept snapshot on the next
// frame), drops the kept snapshots of every other tier and the scene cache. A scene compile error propagates from
// `draw` (the shell's failure view).
//
// Input: canvas touches go to the presenter's `PrismSymphonyInteraction` (picking with the drawn snapshot and the view
// size); the panel holds `PrismSymphonyInputView` (hardware keys, VoiceOver and Switch Control prisms and rings) in a
// shared `SingleViewHost` ("ps.input.host"), with its own interaction of the same level. Every action either produces
// is sent through the `ExperienceActionPort` (the engine supplies the tick); a rule refusal of a play action is turned
// into feedback by `PrismSymphonyInteraction.rejected(_:action:state:)` with the reason of a copy of the refused play,
// other refusals into words. The latest source to select or preview owns the highlight and the preview; its pending
// step clears the other's. Both interactions are made again when the shown level changes. The panel also has native
// buttons (identifiers "ps.…": per adjustable prism − and + (select and turn by one), Select and Start (a set to the
// start index), Undo, Redo, Restart, Check, Hint, levels, watching and settings), the guide view ("ps.guide", feedback
// sentence first, the clue-fallback note) and the level list ("ps.levels"). Hints are the core's ladder
// (`hint.next`); the hint sentence of the ladder's level is searched off the main actor.
//
// Words: the summary and the panel rows reuse the VoiceOver texts of `PrismSymphonyInputMap.controls` (R03-G03-06 and
// 07): each prism reads its transfer and ", voice X to <hue>" for every voice through it, each ring its sound and the
// three arriving hues, so the three voices A, B and C are named with their hues; then the moves, the outcome and
// `PrismGuideFeedback.sentence`.
//
// Probes (FR-R03G0310-004): `PrismSymphonyFrameProbes.frameProbes` of the Scene target (backdrop-top-left and
// backdrop-bottom-left, `dark`): the lit drawing clears black at every tier. None before a frame of the lit drawing
// has been drawn or while it falls back. `probeValues(_:)` gives the core's state for tests as the pairs `level` →
// "ps-001", `solved` → "false".
//
// No purchase, store, network or clock-driven rule: only presentation reads the event clock (the gesture timeouts).
#if os(iOS)
import Foundation
import PrismSymphonyCore
import PrismSymphonyScene
import SwiftUI
import UIKit
import VisualCoreEffects
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreParameters
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreSimulation
import VisualCoreUI

/// One adjustable prism row of the panel: the prism's index, its spoken label, its value and its start index.
struct PrismSymphonyPrismRow: Equatable, Identifiable {
    /// The prism index, 0 … prisms − 1.
    let id: Int
    /// The spoken label, for example "Prism 1".
    let label: String
    /// The VoiceOver value of the prism (`PrismSymphonyInputMap.controls`), for example "transfer +3, place 2 of 4,
    /// voice A to hue 4 (triangle, two marks)" (with ", pending +k, transfer +δ" while a step is pending).
    let value: String
    /// The prism's start index, sent by the row's "Start" button.
    let start: Int
}

/// What the controls show: the latest state the presenter described.
@MainActor
@Observable
final class PrismSymphonyMirror {
    /// The open level's number, 1 … 100.
    var levelNumber: Int = 1
    /// "Level n of 100".
    var levelText: String = ""
    /// "Moves m of b".
    var movesText: String = ""
    /// The status line of the shown play: "Solved. <sentence>" while solved, the status sentence otherwise, "Playing"
    /// while it has nothing to report.
    var statusText: String = ""
    /// Whether the shown play is solved.
    var solved: Bool = false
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
    /// The hint ladder's level, 0 … 3.
    var hintLevel: Int = 0
    /// The adjustable prism rows of the shown level.
    var prisms: [PrismSymphonyPrismRow] = []
    /// The selected adjustable prism, nil without one.
    var selectedPrism: Int?
    /// The spoken summary.
    var summary: String = ""
}

/// Where an interaction output came from.
enum PrismSymphonyInputSource: Equatable {
    /// A canvas touch (the presenter's interaction).
    case canvas
    /// The panel's input view (keys, VoiceOver, Switch Control).
    case panel
}

/// The key of a drawn scene: the shown level, the shown prism indices, the selection and the tier.
struct PrismSymphonySnapshotKey: Equatable {
    /// The level id.
    let levelID: String
    /// The prism indices drawn.
    let indices: [Int]
    /// The selection highlighted (a uniform only), nil without one.
    let selection: PrismSelection?
    /// The quality tier, 0 … 3.
    let tier: Int

    /// The key without the selection: the part that decides the meshes.
    var meshKey: PrismSymphonySnapshotKey {
        PrismSymphonySnapshotKey(levelID: levelID, indices: indices, selection: nil, tier: tier)
    }
}

/// The play and ladder level a hint sentence belongs to.
struct PrismSymphonyHintKey: Equatable {
    /// The fingerprint of the play.
    let fingerprint: String
    /// The ladder level, 1 … 3.
    let level: Int
}

/// The presenter of Prism Symphony (see the file header): the lit drawing with its unlit fallback, the input view,
/// the guide and the level list over a `PrismSymphonyExperienceCore`.
@MainActor
public final class PrismSymphonyPresenter: ExperiencePresenter {
    /// The pure core this presenter draws.
    public typealias Core = PrismSymphonyExperienceCore
    /// The rule refusal codes of the game (`r03-g03.<code>`).
    typealias Rule = PuzzleRuleCode<PrismCodes>

    /// The most cue presentations kept in ``cueLog``.
    static let cueLogLimit: Int = 64
    /// The level count, 100.
    static let levelCount: Int = PrismSymphonyExperienceCore.levelNumbers.upperBound
    /// The prefix of every panel identifier: "ps." (the guide's "ps.guide…" and the list's "ps.levels…" share it).
    static let identifierPrefix: String = "ps."
    /// The identifier of the input view's holder.
    static let inputHostIdentifier: String = "ps.input.host"

    /// Whether Reduce Motion is on.
    let reduceMotion: Bool
    /// Whether Reduce Flashing is on.
    let reduceFlashing: Bool
    /// What the controls show.
    let mirror: PrismSymphonyMirror = PrismSymphonyMirror()
    /// The guide panel (tutorial, idea card, feedback, note; "ps.guide").
    let guideView: PrismSymphonyGuideView = PrismSymphonyGuideView()
    /// The level list ("ps.levels").
    let levelListView: PrismSymphonyLevelListView =
        PrismSymphonyLevelListView(list: PrismLevelList(progress: .fresh), progress: .fresh)
    /// The holder of the panel's input view ("ps.input.host"), swapped per level; the old view's gesture is cancelled.
    let inputHost: SingleViewHost = SingleViewHost(identifier: PrismSymphonyPresenter.inputHostIdentifier)
    /// The system flags read for the clues (tests replace it).
    var systemFlags: @MainActor () -> GuideSystemFlags = {
        GuideSystemFlags(differentiateWithoutColor: UIAccessibility.shouldDifferentiateWithoutColor)
    }
    /// The event clock of the gesture timeouts, the `UITouch.timestamp` clock (tests replace it).
    var eventClock: @MainActor () -> Double = { ProcessInfo.processInfo.systemUptime }

    /// The canvas interaction of the shown level; nil before the first core.
    private(set) var canvas: PrismSymphonyInteraction?
    /// The level id the interactions belong to.
    private(set) var interactionLevelID: String?
    /// The source that last selected or previewed.
    private(set) var activeSource: PrismSymphonyInputSource = .canvas
    /// The latest core seen.
    private(set) var latestCore: PrismSymphonyExperienceCore?
    /// The scene cache of ``cacheLevelID``; nil before the first compile and after `shedCaches`.
    private var sceneCache: PrismSceneCache?
    /// The level the scene cache belongs to.
    private var cacheLevelID: String?
    /// The kept snapshot per tier with its mesh key.
    private var compiledScenes: [Int: (key: PrismSymphonySnapshotKey, snapshot: PrismSceneSnapshot)] = [:]
    /// The snapshot shown now.
    private(set) var currentSnapshot: PrismSceneSnapshot?
    /// The level of ``currentSnapshot``.
    private(set) var currentLevel: PrismSymphonyLevel?
    /// The settings of ``currentSnapshot`` (the preview settings).
    private(set) var currentSettings: PrismSettings?
    /// The key of ``currentSnapshot`` with the shown selection.
    private(set) var currentKey: PrismSymphonySnapshotKey?
    /// Scene compilations since creation (tests: a frame without a change compiles nothing).
    private(set) var compileCount: Int = 0
    /// The effect scene around the lit drawing; nil before setup and after teardown.
    private(set) var effect: EffectScene?
    /// The key the drawing holds.
    private var drawnKey: PrismSymphonySnapshotKey?
    /// The tier whose look the drawing holds.
    private var drawnTier: Int?
    /// The orbit the drawing's camera was made from.
    private var drawnOrbit: BoundedOrbit?
    /// Whether a frame of the lit drawing (not its fallback) has been drawn since the effect scene was made.
    private(set) var litFrameDrawn: Bool = false
    /// The programs compiled in `setup`, released in `teardown`.
    private var warmPrograms: [ShaderProgram] = []
    /// Why warming a program failed, if it did (the lit drawing then falls back on the first frame).
    private(set) var warmFailure: String?
    /// The port of the controls (set by `makeControls`, `send` and `pointer`).
    private weak var port: ExperienceActionPort?
    /// The tutorial step shown (0 turn, 1 check, 2 back, 3 free, 4 done).
    private(set) var tutorialStep: Int = 0
    /// Levels whose idea card was acknowledged.
    private var dismissedCards: Set<String> = []
    /// The last refusal or announcement, shown until the next accepted action.
    private(set) var message: String?
    /// The hint sentence shown, nil without one.
    private(set) var hintText: String?
    /// The play and ladder level the hint sentence belongs to.
    private var hintKey: PrismSymphonyHintKey?
    /// The hint search under way (off the main actor).
    private(set) var hintTask: Task<Void, Never>?
    /// The fingerprint of the solved play being celebrated and the frame time its celebration started.
    private var celebration: (fingerprint: String, start: Double?)?
    /// The celebration factor of the last frame (tests).
    private(set) var lastCelebration: Double = 1
    /// The presentations of the refusal cues, oldest first, at most ``cueLogLimit`` (tests and diagnostics).
    private(set) var cueLog: [GuideCuePresentation] = []
    /// The progress the level list shows.
    private var listedProgress: PrismProgress = .fresh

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
        levelListView.onRefused = { [weak self] refusal in
            self?.say(refusal.text)
        }
    }

    // MARK: Values read from the core

    /// The play drawn: the watched copy while watching, else the open level's play.
    static func shown(_ core: PrismSymphonyExperienceCore) -> (level: PrismSymphonyLevel,
                                                               state: PrismSymphonyState, watching: Bool) {
        if let watching = core.watchState { return (watching.play.level, watching.play.state, true) }
        return (core.play.level, core.playState, false)
    }

    /// The level number of a catalog id "ps-NNN", or nil.
    static func levelNumber(_ id: String) -> Int? {
        PrismProgress.number(of: id)
    }

    /// The catalog id of level `number`: "ps-" and three digits.
    static func levelID(_ number: Int) -> String {
        PrismProgress.id(of: number)
    }

    /// The tier drawn: the core's, clamped to the look table.
    static func drawTier(_ core: PrismSymphonyExperienceCore) -> Int {
        min(max(core.qualityTier, 0), PrismLookTable.standard.tiers.count - 1)
    }

    /// Whether `status` is solved.
    static func isSolved(_ status: PrismStatus) -> Bool {
        if case .solved = status { return true }
        return false
    }

    /// The core's state for tests: `level` → the open level id, `solved` → "true" while the open play is solved.
    static func probeValues(_ core: PrismSymphonyExperienceCore) -> [String: String] {
        ["level": core.levelID, "solved": isSolved(core.playState.status) ? "true" : "false"]
    }

    /// The outcome in words: "solved", "failed" or "not solved yet".
    static func outcomeText(_ core: PrismSymphonyExperienceCore) -> String {
        switch core.outcome?.code {
        case PrismSymphonyExperienceCore.solvedCode?: "solved"
        case PrismSymphonyExperienceCore.failedCode?: "failed"
        default: "not solved yet"
        }
    }

    /// The control and values of a play action of an interaction (the engine supplies the tick).
    static func control(for move: PrismSymphonyAction) -> (control: String, values: [Double]) {
        switch move {
        case .turn(let prism, let by, _): ("prism.turn", [Double(prism), Double(by)])
        case .set(let prism, let index, _): ("prism.set", [Double(prism), Double(index)])
        case .undo: ("play.undo", [])
        case .redo: ("play.redo", [])
        case .restart: ("play.restart", [])
        case .commit: ("play.commit", [])
        }
    }

    /// The panel identifier of element `name`: "ps." and the name.
    static func identifier(_ name: String) -> String {
        identifierPrefix + name
    }

    /// The root clue of every ring of `level` with a fixed root, by junction index (`PrismClueSet`).
    static func clueRoots(_ level: PrismSymphonyLevel) -> [Int: HueGlyphClue] {
        var roots: [Int: HueGlyphClue] = [:]
        for junction in level.junctions.indices {
            if let clue = PrismClueSet.ring(junction: junction, level: level) { roots[junction] = clue }
        }
        return roots
    }

    // MARK: Scene

    /// The snapshot of `level` at `settings` and `tier`: the kept one of that tier when its key matches, else a cache
    /// snapshot (the cache is made again for another level).
    private func compiled(_ level: PrismSymphonyLevel, settings: PrismSettings,
                          tier: Int) throws -> PrismSceneSnapshot {
        let key: PrismSymphonySnapshotKey = PrismSymphonySnapshotKey(levelID: level.id, indices: settings.indices,
                                                                     selection: nil, tier: tier)
        if let kept = compiledScenes[tier], kept.key == key { return kept.snapshot }
        var cache: PrismSceneCache = (cacheLevelID == level.id ? sceneCache : nil) ?? PrismSceneCache(level: level)
        // Released while the local copy mutates, so the cache's dictionaries are not copied.
        sceneCache = nil
        defer {
            sceneCache = cache
            cacheLevelID = level.id
        }
        let snapshot: PrismSceneSnapshot = try cache.snapshot(settings: settings, tier: tier)
        compileCount += 1
        compiledScenes[tier] = (key: key, snapshot: snapshot)
        return snapshot
    }

    /// The panel's input view shown, nil before the first level.
    private var inputView: PrismSymphonyInputView? { inputHost.shown as? PrismSymphonyInputView }

    /// The interaction that last selected or previewed: the panel's input view's or the canvas'.
    private var activeInteraction: PrismSymphonyInteraction? {
        if activeSource == .panel, let interaction = inputView?.interaction { return interaction }
        return canvas
    }

    /// The selection shown: the active interaction's, nil while watching.
    private func shownSelection(watching: Bool) -> PrismSelection? {
        watching ? nil : activeInteraction?.selection
    }

    /// Brings the interactions, the shown scene and the input view in line with `core`: new interactions when the
    /// shown level changed, then the scene at the preview settings (compiled only when its mesh key changed).
    @discardableResult
    private func refreshScene(_ core: PrismSymphonyExperienceCore) throws -> PrismSceneSnapshot {
        let shown = Self.shown(core)
        let tier: Int = Self.drawTier(core)
        if interactionLevelID != shown.level.id || canvas == nil {
            let base: PrismSceneSnapshot = try compiled(shown.level, settings: shown.state.settings, tier: tier)
            canvas = PrismSymphonyInteraction(level: shown.level, snapshot: base)
            // Set before the swap, so nothing the old view still delivers makes the interactions again.
            interactionLevelID = shown.level.id
            let view: PrismSymphonyInputView = PrismSymphonyInputView()
            view.onOutput = { [weak self] (output: PrismInteractionOutput) in
                self?.deliver(output, from: .panel)
            }
            inputHost.install(view, cancel: { (old: UIView) in
                guard let old = old as? PrismSymphonyInputView else { return }
                // The old view's cancel belongs to the level left: it is not delivered.
                old.onOutput = nil
                old.cancelGesture()
            })
            activeSource = .canvas
            drawnOrbit = nil
        }
        let settings: PrismSettings = shown.watching ? shown.state.settings
            : (activeInteraction?.previewSettings(shown.state) ?? shown.state.settings)
        let snapshot: PrismSceneSnapshot = try compiled(shown.level, settings: settings, tier: tier)
        currentSnapshot = snapshot
        currentLevel = shown.level
        currentSettings = settings
        currentKey = PrismSymphonySnapshotKey(levelID: shown.level.id, indices: settings.indices,
                                              selection: shownSelection(watching: shown.watching), tier: tier)
        inputView?.update(level: shown.level, snapshot: snapshot, state: shown.state, tick: shown.state.lastTick)
        return snapshot
    }

    /// The comfort settings of `settings` under this presenter's switches and the system flags.
    private func comfort(_ settings: GuideSettings) -> GuideComfort {
        GuideComfort(settings: settings, shellReduceFlashing: reduceFlashing ? .on : .off,
                     shellReduceMotion: reduceMotion ? .on : .off, system: systemFlags())
    }

    // MARK: ExperiencePresenter: GPU

    /// Compiles the four lit programs through the registry's cache and sets the effect scene up when a snapshot is
    /// already known. A program that fails is recorded in ``warmFailure``; the lit drawing then takes its unlit
    /// fallback on the first frame.
    public func setup(_ context: RenderContext) throws {
        releaseWarmPrograms(context.resources)
        warmFailure = nil
        for classIndex in PrismSymphonyShaders.classOrder {
            guard let partClass = PrismPartClass(rawValue: classIndex) else { continue }
            let source: LitProgramSource = PrismSymphonyShaders.programSource(partClass: partClass)
            do {
                let program: ShaderProgram = try context.resources.program(
                    vertex: source.vertex, fragment: source.fragment, vertexName: source.vertexName,
                    fragmentName: source.fragmentName)
                warmPrograms.append(program)
            } catch {
                warmFailure = "\(partClass): \(error)"
            }
        }
        if let effect {
            litFrameDrawn = false
            try effect.setup(context)
        } else if let snapshot = currentSnapshot, let level = currentLevel, let settings = currentSettings,
                  let core = latestCore {
            _ = try makeEffect(snapshot, level: level, settings: settings, tier: Self.drawTier(core),
                               context: context)
        }
    }

    /// Follows the new drawable size.
    public func resize(_ context: RenderContext) {
        effect?.resize(context)
    }

    /// The effect scene around a new lit drawing of `snapshot` (of `level` at `settings`) at `tier`'s look, set up
    /// on `context`.
    private func makeEffect(_ snapshot: PrismSceneSnapshot, level: PrismSymphonyLevel, settings: PrismSettings,
                            tier: Int, context: RenderContext) throws -> EffectScene {
        let made: EffectScene = try PrismSymphonyPresentation.scene(snapshot: snapshot, level: level,
                                                                    settings: settings, tier: tier,
                                                                    reduceFlashing: reduceFlashing)
        try made.setup(context)
        effect = made
        drawnKey = currentKey
        drawnTier = tier
        drawnOrbit = nil
        litFrameDrawn = false
        return made
    }

    /// The lit drawing inside the effect scene, nil without one.
    var drawing: PrismSymphonyLitDrawing? {
        guard let effect else { return nil }
        return PrismSymphonyPresentation.litDrawing(of: effect)
    }

    /// Draws the shown play of `core` at the core's tier (see the file header).
    public func draw(_ core: PrismSymphonyExperienceCore, tier: Int, context: RenderContext,
                     frame: FrameInfo) throws {
        follow(core)
        let snapshot: PrismSceneSnapshot = try refreshScene(core)
        let drawTier: Int = Self.drawTier(core)
        let shown = Self.shown(core)
        let settings: PrismSettings = currentSettings ?? shown.state.settings
        let scene: EffectScene = try effect ?? makeEffect(snapshot, level: shown.level, settings: settings,
                                                          tier: drawTier, context: context)
        guard let lit = PrismSymphonyPresentation.litDrawing(of: scene) else { return }
        if drawnKey?.meshKey != currentKey?.meshKey {
            lit.update(snapshot: snapshot, level: shown.level, settings: settings)
        }
        drawnKey = currentKey
        if drawnTier != drawTier {
            PrismSymphonyPresentation.apply(PrismLookTable.standard.tiers[drawTier], reduceFlashing: reduceFlashing,
                                            to: scene)
            drawnTier = drawTier
        }
        if let canvas, drawnOrbit != canvas.orbit {
            lit.camera = canvas.camera
            drawnOrbit = canvas.orbit
        }
        let guide: GuideComfort = comfort(core.settings)
        lit.setHighlight(shownSelection(watching: shown.watching),
                         gain: PrismSymphonyInputSettings.standard.highlightGain)
        lit.setComfort(guide)
        lit.setClues(guide.clues, roots: Self.clueRoots(shown.level))
        lit.setBeat(frame.index)
        lastCelebration = celebrationFactor(shown.state, time: frame.time)
        lit.setCelebration(factor: lastCelebration)
        advanceGestureClocks()
        let fellBack: Bool = lit.fallbackReason != nil
        try scene.render(context, frame: frame)
        litFrameDrawn = lit.fallbackReason == nil
        if fellBack != (lit.fallbackReason != nil) { showGuide(core) }
    }

    /// The celebration glow of `state` at frame time `time`: 1 unless solved; from the first frame that shows a solve,
    /// `GuideCelebration.glowFactor` (the reduced ramp under Reduce Motion or Reduce Flashing).
    private func celebrationFactor(_ state: PrismSymphonyState, time: Double) -> Double {
        guard Self.isSolved(state.status) else {
            celebration = nil
            return 1
        }
        let now: Double = time.isFinite ? max(0, time) : 0
        let fingerprint: String = state.fingerprint
        if celebration?.fingerprint != fingerprint { celebration = (fingerprint: fingerprint, start: now) }
        let start: Double = celebration?.start ?? now
        return GuideCelebration.glowFactor(t: now - start, reduced: reduceMotion || reduceFlashing)
    }

    /// Advances both interactions' gesture timeouts to the event clock; a canvas output is delivered when it carries
    /// anything or changed the selection or the pending step.
    private func advanceGestureClocks() {
        let now: Double = eventClock()
        guard now.isFinite else { return }
        inputView?.time(now: now)
        guard let before = canvas else { return }
        guard let output = canvas?.time(now: now) else { return }
        if !Self.isQuiet(output) || output.selection != before.selection || output.pending != before.pending {
            deliver(output, from: .canvas)
        }
    }

    /// Tears the effect scene and the lit drawing down (every buffer, program and target, the unlit fallback's too),
    /// releases the warmed programs and drops the drawing.
    public func teardown(_ context: RenderContext) {
        effect?.teardown(context)
        effect = nil
        drawnKey = nil
        drawnTier = nil
        drawnOrbit = nil
        litFrameDrawn = false
        releaseWarmPrograms(context.resources)
    }

    /// Releases the warmed programs (a program the drawing already released is skipped by the registry).
    private func releaseWarmPrograms(_ registry: ResourceRegistry) {
        for program in warmPrograms { registry.release(program) }
        warmPrograms = []
    }

    /// Releases the drawing's GPU objects (rebuilt from the kept snapshot on the next frame), drops the kept
    /// snapshots of every tier but the shown one and the scene cache (made again at the next compile). Run on the
    /// memory warning.
    public func shedCaches() {
        drawing?.releaseGPU()
        let tier: Int? = currentKey?.tier
        for key in Array(compiledScenes.keys) where key != tier { compiledScenes[key] = nil }
        sceneCache = nil
        cacheLevelID = nil
    }

    /// The probes of a drawn frame: `PrismSymphonyFrameProbes.frameProbes` (the two left backdrop corners, `dark`:
    /// the lit drawing clears black at every tier); none before a frame of the lit drawing has been drawn or while
    /// it falls back to the unlit picture. They do not depend on pixels read back or on the core.
    public func probes(_ core: PrismSymphonyExperienceCore) -> [FrameProbe] {
        guard litFrameDrawn, let lit = drawing, lit.fallbackReason == nil else { return [] }
        return PrismSymphonyFrameProbes.frameProbes
    }

    // MARK: State in words

    /// Takes `core` in: the level list, the tutorial step and the hint follow it.
    private func follow(_ core: PrismSymphonyExperienceCore) {
        latestCore = core
        tutorialStep = max(tutorialStep, core.progress.tutorialStep)
        if listedProgress != core.progress {
            listedProgress = core.progress
            levelListView.update(PrismLevelList(progress: core.progress), progress: core.progress)
        }
        if let hintKey, hintKey != Self.currentHintKey(core) { clearHint() }
    }

    /// The play and ladder level the hint of `core` belongs to (nil while watching or at ladder level 0).
    private static func currentHintKey(_ core: PrismSymphonyExperienceCore) -> PrismSymphonyHintKey? {
        guard core.watchState == nil, core.hintLevel > 0 else { return nil }
        return PrismSymphonyHintKey(fingerprint: core.playState.fingerprint, level: core.hintLevel)
    }

    /// The VoiceOver controls of the shown play (`PrismSymphonyInputMap.controls`: every prism, then every ring),
    /// with the active interaction's pending step.
    private func controls(_ core: PrismSymphonyExperienceCore) -> [ObjectControl] {
        let shown = Self.shown(core)
        let pending: PrismPendingStep? = shown.watching ? nil : activeInteraction?.pending
        return PrismSymphonyInputMap.controls(level: shown.level, state: shown.state, pending: pending)
    }

    /// The adjustable prism rows of `controls` for the shown level.
    private static func rows(_ controls: [ObjectControl], level: PrismSymphonyLevel) -> [PrismSymphonyPrismRow] {
        var rows: [PrismSymphonyPrismRow] = []
        for control in controls where control.kind == .adjustable {
            guard control.id >= 0, control.id < level.prisms.count else { continue }
            rows.append(PrismSymphonyPrismRow(id: control.id, label: control.label, value: control.value,
                                              start: level.prisms[control.id].start))
        }
        return rows
    }

    /// The state in words: "Prism Symphony. Level n of 100, ps-00n.", watching, every prism's and ring's VoiceOver
    /// reading (which names the voices A, B and C with their hues), the moves, the outcome and the status sentence,
    /// then the tutorial instruction, the hint and the last message. Also refreshes the panel and the guide.
    public func describe(_ core: PrismSymphonyExperienceCore) -> String {
        follow(core)
        _ = try? refreshScene(core)
        let shown = Self.shown(core)
        let number: Int = Self.levelNumber(core.levelID) ?? 0
        let listed: [ObjectControl] = controls(core)
        let sentence: String? = PrismGuideFeedback.sentence(for: shown.state.status, level: shown.level,
                                                            settings: shown.state.settings)
        let solved: Bool = Self.isSolved(shown.state.status)
        mirror.levelNumber = number
        mirror.levelText = "Level \(number) of \(Self.levelCount)"
        mirror.movesText = "Moves \(shown.state.movesSpent) of \(shown.level.budget)"
        mirror.solved = solved
        mirror.statusText = Self.statusText(sentence: sentence, solved: solved)
        mirror.message = message
        mirror.watchText = core.watchText
        mirror.hasKept = core.keptSolution(level: core.levelID) != nil
        mirror.tutorialOn = core.settings.tutorial
        mirror.hintLevel = core.hintLevel
        switch core.settings.clues {
        case .on: mirror.clues = 1
        case .off: mirror.clues = 2
        default: mirror.clues = 0
        }
        refreshRows(core, controls: listed)
        let instruction: String? = PrismTutorial.instruction(progress: PrismTutorial.restore(step: tutorialStep),
                                                             levelID: core.levelID, enabled: core.settings.tutorial)
        var text: String = "Prism Symphony. Level \(number) of \(Self.levelCount), \(core.levelID). "
        if let watch = core.watchText, let watching = core.watchState {
            text += "Watching the kept solution of \(watching.level), \(watch). "
        }
        for control in listed { text += "\(control.label): \(control.value). " }
        text += "Moves \(shown.state.movesSpent) of \(shown.level.budget). Outcome: \(Self.outcomeText(core))."
        if let sentence { text += " " + sentence }
        if let instruction { text += " Tutorial: " + instruction }
        if let hintText { text += " Hint: " + hintText }
        if let message { text += " " + message }
        mirror.summary = text
        showGuide(core)
        return text
    }

    /// The status line: "Solved. <sentence>" while solved, the sentence otherwise, "Playing" without one.
    static func statusText(sentence: String?, solved: Bool) -> String {
        guard let sentence, !sentence.isEmpty else { return solved ? "Solved" : "Playing" }
        return solved ? "Solved. " + sentence : sentence
    }

    /// Shows the guide: the feedback (the last message, the hint, the watching text or the status sentence), over
    /// the idea card and the tutorial instruction, and the clue-fallback note.
    private func showGuide(_ core: PrismSymphonyExperienceCore) {
        let enabled: Bool = core.settings.tutorial
        let instruction: String? = PrismTutorial.instruction(progress: PrismTutorial.restore(step: tutorialStep),
                                                             levelID: core.levelID, enabled: enabled)
        var card: String?
        if !dismissedCards.contains(core.levelID) {
            card = PrismTutorial.ideaCard(levelID: core.levelID, progress: core.progress, enabled: enabled)
        }
        let shown = Self.shown(core)
        let status: String? = PrismGuideFeedback.sentence(for: shown.state.status, level: shown.level,
                                                          settings: shown.state.settings)
        let feedback: String? = message ?? hintText ?? core.watchText ?? status
        guideView.hintLevel = core.hintLevel
        guideView.note = PrismComfortMapping.notice(comfort: comfort(core.settings),
                                                    fallbackActive: drawing?.fallbackReason != nil)
        guideView.show(instruction: instruction, card: card, feedback: feedback)
    }

    // MARK: Controls

    /// The panel: the native buttons (sent through ``send(_:_:port:explainPlayRefusal:)``), the guide, the input view
    /// and the level list, each UIKit view wrapped with the shared `HostedUIView`.
    public func makeControls(_ port: ExperienceActionPort) -> AnyView {
        self.port = port
        return AnyView(PrismSymphonyControls(mirror: mirror, guideView: guideView, inputHost: inputHost,
                                             levelListView: levelListView,
                                             sendAction: { [weak self] (control: String, values: [Double]) in
                                                 self?.send(control, values, port: port)
                                             },
                                             selectAction: { [weak self] (prism: Int) in self?.selectPrism(prism) },
                                             hintAction: { [weak self] in self?.requestHint() }))
    }

    /// Canvas gestures turn and set prisms.
    public var gestureActions: Set<String> { ["prism.turn", "prism.set"] }

    /// The native controls send every declared control.
    public var nativeActions: Set<String> { Set(Core.actionIDs) }

    /// Routes a canvas touch through the canvas interaction with the shown snapshot and the view size in points.
    /// Nothing happens before the first core.
    public func pointer(_ event: PointerEvent, viewSize: Vec2, port: ExperienceActionPort) {
        self.port = port
        guard let core = latestCore, let snapshot = currentSnapshot else { return }
        let state: PrismSymphonyState = Self.shown(core).state
        guard let output = canvas?.handle(event, viewport: viewSize, snapshot: snapshot, state: state,
                                          tick: state.lastTick) else { return }
        deliver(output, from: .canvas)
    }

    /// Forgets every touch in progress: nothing is sent and no step stays pending.
    public func cancelPointers() {
        _ = canvas?.cancel()
        inputView?.cancelGesture()
        if let core = latestCore { _ = try? refreshScene(core) }
    }

    /// Selects adjustable prism `prism` on the canvas interaction (a panel button), which then owns the highlight;
    /// a fixed prism, an index outside the level or watching changes nothing.
    func selectPrism(_ prism: Int) {
        guard let core = latestCore, core.watchState == nil else { return }
        guard let output = canvas?.select(prism: prism, state: core.playState) else { return }
        deliver(output, from: .canvas)
    }

    /// Whether `output` carries no action, camera change or feedback.
    private static func isQuiet(_ output: PrismInteractionOutput) -> Bool {
        output.actions.isEmpty && !output.cameraChanged && output.feedback.isEmpty
    }

    /// Handles one interaction output from `source`: a pending step clears the other source's, the source becomes
    /// the active one when it selects or previews, every action is sent, every piece of feedback is shown.
    func deliver(_ output: PrismInteractionOutput, from source: PrismSymphonyInputSource) {
        if output.pending != nil, let core = latestCore {
            let state: PrismSymphonyState = Self.shown(core).state
            switch source {
            case .canvas: inputView?.perform(.clearPending)
            case .panel: _ = canvas?.command(.clearPending, state: state, tick: state.lastTick)
            }
        }
        if output.pending != nil || output.selection != nil { activeSource = source }
        present(output.feedback)
        for move in output.actions {
            guard let port else { break }
            let sent = Self.control(for: move)
            let result: ActionResult = send(sent.control, sent.values, port: port, explainPlayRefusal: false)
            if !result.isAccepted, let feedback = rejection(result, move: move, source: source) {
                present(feedback)
            }
        }
        if let core = latestCore {
            _ = try? refreshScene(core)
            refreshRows(core, controls: controls(core))
            showGuide(core)
        }
    }

    /// Refreshes the panel rows and the selected prism (a pending step changes a prism's value without an accepted
    /// action, so the shell does not describe the core then).
    private func refreshRows(_ core: PrismSymphonyExperienceCore, controls listed: [ObjectControl]) {
        let shown = Self.shown(core)
        let rows: [PrismSymphonyPrismRow] = Self.rows(listed, level: shown.level)
        if mirror.prisms != rows { mirror.prisms = rows }
        var selected: Int?
        if case .prism(let prism)? = shownSelection(watching: shown.watching) { selected = prism }
        if mirror.selectedPrism != selected { mirror.selectedPrism = selected }
    }

    /// The interaction's feedback for a refused play action: the refused play is copied from the latest core and
    /// asked once more, which gives the typed refusal. Nil for a refusal that is not the play's.
    private func rejection(_ result: ActionResult, move: PrismSymphonyAction,
                           source: PrismSymphonyInputSource) -> [PrismFeedback]? {
        guard case .rejected(.rule(let code)) = result, let core = latestCore, core.watchState == nil,
              code.hasPrefix(PrismCodes.codePrefix + ".") else { return nil }
        var copy: PrismSymphonyPlay = core.play
        guard case .failure(let refused) = copy.apply(move) else { return nil }
        let interaction: PrismSymphonyInteraction? = source == .panel ? inputView?.interaction : canvas
        return interaction?.rejected(refused.reason, action: move, state: core.playState)
    }

    /// Shows the announcements of `feedback` and logs the cue presentations.
    private func present(_ feedback: [PrismFeedback]) {
        let settings: GuideSettings = latestCore?.settings ?? .standard
        for item in feedback {
            switch item {
            case .cue(let cue, prism: _):
                cueLog.append(PrismComfortMapping.cue(cue, comfort: comfort(settings)))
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

    /// The words of a refusal that the play's own feedback does not cover; nil for a play rule's refusal of an
    /// interaction's action.
    private func refusalText(_ result: ActionResult, control: String, values: [Double],
                             explainPlayRefusal: Bool) -> String? {
        guard case .rejected(let rejection) = result else { return nil }
        guard case .rule(let code) = rejection else { return SceneAnnouncements.notPossible }
        switch code {
        case Rule.locked:
            if let core = latestCore, let value = values.first, value.isFinite,
               case .failure(let refusal) = core.progress.open(Self.levelID(Int(value))) {
                return refusal.text
            }
            return "That level is locked."
        case Rule.noSolution: return "There is no kept solution to watch."
        case Rule.watchEnd: return "The kept solution has no more steps."
        case Rule.watching: return "Stop watching first."
        case Rule.notWhole: return SceneAnnouncements.notPossible
        default:
            // A play rule's refusal is announced by the interaction's feedback when it came from one; a panel button
            // gets the same words here.
            if control.hasPrefix("prism.") || control.hasPrefix("play.") {
                guard explainPlayRefusal else { return nil }
                var prism: Int?
                if control.hasPrefix("prism."), let value = values.first, value.isFinite { prism = Int(value) }
                return latestCore.map { (core: PrismSymphonyExperienceCore) -> String in
                    Self.playRefusalText(code, prism: prism, level: core.play.level, status: core.playState.status)
                }
            }
            return SceneAnnouncements.notPossible
        }
    }

    /// The words of a play rule refusal code `r03-g03.<reason>` (`PrismSymphonyInputMap.refusalText`, the shared "not
    /// possible" text for a reason without words or an unknown code); `prism` is the action's prism, if any.
    static func playRefusalText(_ code: String, prism: Int?, level: PrismSymphonyLevel,
                                status: PrismStatus) -> String {
        let raw: String = String(code.dropFirst(PrismCodes.codePrefix.count + 1))
        guard let reason = RejectReason(rawValue: raw) else { return SceneAnnouncements.notPossible }
        return PrismSymphonyInputMap.refusalText(reason, prism: prism, level: level, status: status)
            ?? SceneAnnouncements.notPossible
    }

    // MARK: Tutorial and hints

    /// The tutorial's events (R03-G03-07): an accepted turn or set completes step 0; a solve of ps-001 step 1; a solve
    /// of ps-002 step 2.
    private func advanceTutorial(after control: String) {
        guard let core = latestCore else { return }
        if control == "prism.turn" || control == "prism.set", tutorialStep == 0 {
            tutorialStep = 1
        }
        if control == "play.commit", Self.isSolved(core.playState.status) {
            if core.levelID == "ps-001", tutorialStep == 1 { tutorialStep = 2 }
            if core.levelID == "ps-002", tutorialStep == 2 { tutorialStep = 3 }
        }
    }

    /// The guide's acknowledge button: hides the idea card shown, else acknowledges the tutorial's last step.
    func acknowledge() {
        guard let core = latestCore else { return }
        let card: String? = PrismTutorial.ideaCard(levelID: core.levelID, progress: core.progress,
                                                   enabled: core.settings.tutorial)
        if card != nil, !dismissedCards.contains(core.levelID) {
            dismissedCards.insert(core.levelID)
        } else if tutorialStep == 3 {
            tutorialStep = 4
        } else {
            say(PrismGuideFeedback.nothingToAcknowledge)
            return
        }
        showGuide(core)
    }

    /// The hint buttons: sends `hint.next` (the core's ladder one level up, capped at 3), then searches the hint
    /// sentence of the new level for the shown play off the main actor.
    func requestHint() {
        guard let port, let before = latestCore, before.watchState == nil else { return }
        let result: ActionResult = send("hint.next", [], port: port)
        guard result.isAccepted, let core = latestCore, let key = Self.currentHintKey(core) else { return }
        let play: PrismSymphonyPlay = core.play
        hintTask?.cancel()
        hintKey = key
        hintTask = Task { [weak self] in
            let hint: PrismHint = await Task.detached {
                PrismGuideFeedback.hint(level: play.level, play: play, ladderLevel: key.level)
            }.value
            guard let self, !Task.isCancelled, self.hintKey == key else { return }
            self.hintText = hint.text
            if let core = self.latestCore { self.showGuide(core) }
        }
    }

    /// Hides the hint and cancels its search.
    private func clearHint() {
        hintTask?.cancel()
        hintTask = nil
        hintText = nil
        hintKey = nil
    }
}

/// The control panel of Prism Symphony: labelled buttons only (no segmented picker), each with a fixed accessibility
/// identifier "ps.<name>", then the guide, the input view and the level list.
struct PrismSymphonyControls: View {
    /// What the panel shows.
    let mirror: PrismSymphonyMirror
    /// The guide view.
    let guideView: PrismSymphonyGuideView
    /// The holder of the input view.
    let inputHost: SingleViewHost
    /// The level list.
    let levelListView: PrismSymphonyLevelListView
    /// Sends a control with its values through the presenter.
    let sendAction: (String, [Double]) -> Void
    /// Selects an adjustable prism through the presenter.
    let selectAction: (Int) -> Void
    /// Asks the presenter for the next hint.
    let hintAction: () -> Void

    /// The text size: rows become columns at accessibility sizes.
    @Environment(\.dynamicTypeSize) private var typeSize

    /// The widest the panel grows.
    static let readableWidth: CGFloat = 520

    /// The panel.
    var body: some View {
        ScrollView(.vertical) {
            VStack(alignment: .leading, spacing: 8) {
                header
                ForEach(mirror.prisms) { (row: PrismSymphonyPrismRow) in prismRow(row) }
                row {
                    button("Undo", "undo") { sendAction("play.undo", []) }
                    button("Redo", "redo") { sendAction("play.redo", []) }
                    button("Restart", "restart") { sendAction("play.restart", []) }
                    button("Check", "commit") { sendAction("play.commit", []) }
                }
                row {
                    button("Hint", "hint") { hintAction() }
                    button("Previous level", "previous-level") {
                        sendAction("level.open", [Double(max(mirror.levelNumber - 1, 1))])
                    }
                    button("Next level", "next-level") {
                        sendAction("level.open", [Double(min(mirror.levelNumber + 1,
                                                             PrismSymphonyPresenter.levelCount))])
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
                // The hosted views carry their own identifiers ("ps.guide", "ps.input.host", "ps.levels").
                HostedUIView(guideView)
                    .frame(minHeight: 120)
                HostedUIView(inputHost)
                    .frame(height: 120)
                HostedUIView(levelListView)
                    .frame(height: 260)
            }
            .padding(12)
            .frame(maxWidth: Self.readableWidth, alignment: .leading)
        }
    }

    /// The level, moves, status, watching and message lines.
    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(mirror.levelText).font(.headline)
                .accessibilityIdentifier(PrismSymphonyPresenter.identifier("level"))
            Text(mirror.movesText)
                .accessibilityIdentifier(PrismSymphonyPresenter.identifier("moves"))
            Text(mirror.statusText)
                .accessibilityIdentifier(PrismSymphonyPresenter.identifier("status"))
            if let watch = mirror.watchText {
                Text(watch).accessibilityIdentifier(PrismSymphonyPresenter.identifier("watch-position"))
            }
            if let message = mirror.message {
                Text(message).accessibilityIdentifier(PrismSymphonyPresenter.identifier("message"))
            }
        }
    }

    /// One adjustable prism: its reading element `prism.N` (label and VoiceOver value), then −, + (each selects the
    /// prism and turns it by one place), Select and Start.
    private func prismRow(_ prism: PrismSymphonyPrismRow) -> some View {
        let selected: Bool = mirror.selectedPrism == prism.id
        return VStack(alignment: .leading, spacing: 4) {
            Text("\(prism.label): \(prism.value)")
                .accessibilityLabel(prism.label)
                .accessibilityValue(prism.value)
                .accessibilityIdentifier(PrismSymphonyPresenter.identifier("prism.\(prism.id)"))
            row {
                button("Turn \(prism.label) back", "prism.\(prism.id).minus", title: "\u{2212}") {
                    selectAction(prism.id)
                    sendAction("prism.turn", [Double(prism.id), -1])
                }
                button("Turn \(prism.label) forward", "prism.\(prism.id).plus", title: "+") {
                    selectAction(prism.id)
                    sendAction("prism.turn", [Double(prism.id), 1])
                }
                button(selected ? "\(prism.label), selected" : "Select \(prism.label)", "prism.\(prism.id).select",
                       title: selected ? "Selected" : "Select") {
                    selectAction(prism.id)
                }
                button("Set \(prism.label) to its start", "prism.\(prism.id).start", title: "Start") {
                    sendAction("prism.set", [Double(prism.id), Double(prism.start)])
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

    /// A bordered button with accessibility label `label`, identifier "ps.<name>" and visible `title` (the label when
    /// nil).
    private func button(_ label: String, _ name: String, title: String? = nil,
                        action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title ?? label).frame(minWidth: 44, minHeight: 44)
        }
        .buttonStyle(.bordered)
        .accessibilityLabel(label)
        .accessibilityIdentifier(PrismSymphonyPresenter.identifier(name))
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
