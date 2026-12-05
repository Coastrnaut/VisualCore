// RippleClockworkPresenter — feature R03-G02-10 T-R03G0210-010 (agent G) (FR-R03G0210-002, 004; research R7; plan
// "Architecture and flow"; contract specs/r03-g02-10-implementation-lock-and-device-read/contracts/api.md). The
// adapter of Ripple Clockwork to the shared experience host, on the pattern of Harmonic Helix's presenter
// (R03-G01-10). It adds no rule, look or shader: it routes the R03-G02-04 … 09 pieces.
//
// Drawing: the shown play is the open level's play, or the watched copy while watching. Its scene is a
// `ClockSceneCache` snapshot of the shown level at the preview settings of the active interaction (the dial steps with
// the pending turn applied and the selector positions), scene tick `ClockGolden.tick` (0) and tier
// `core.qualityTier`, with the ripple sheet `ClockRippleSheet.build` of the same settings, tick and the tier's look.
// The snapshot and its sheet are compiled only when the snapshot key (shown level, dial steps, selector positions,
// tier) changed; one compiled entry is kept per tier, and the cache is made again when the shown level changes. A sheet
// that cannot be built is left out with its reason (the lit drawing's `sheetReason`); every part still draws. The
// entry is drawn by `RippleClockworkLitDrawing` inside the shared `EffectScene` (`RippleClockworkPresentation.scene`)
// at the tier's look; a tier change applies the look (`RippleClockworkPresentation.apply`, uniforms and the glow
// graph) and hands the tier's sheet over through `update(snapshot:sheet:sheetReason:)`. The camera is the canvas
// interaction's bounded orbit; the selected gear's ring is highlighted (`RippleClockworkInputSettings.standard
// .highlightGain`); the clues follow `GuideComfort`; a solve celebrates with `GuideCelebration.glowFactor(t:reduced:)`.
//
// Lifecycle: `setup` compiles the six lit programs (matte, sheet, path, node, ring, particle) through the registry's
// program cache, so the first frame finds them cached, and sets the effect scene up when an entry is already known
// (the shell describes the prepared core before the host exists). A lit program that fails is the lit drawing's own
// fail-closed fallback: it hands drawing to `RippleClockworkGeometryDrawing` (the unlit R03-G02-04 picture) and no
// probe is declared then. `teardown` tears the effect scene down (every buffer, program and target), releases the
// warmed programs and drops the drawing; the next `setup` or frame builds it again. `shedCaches` releases the
// drawing's meshes (rebuilt from the kept entry on the next frame), drops the kept entries of every other tier and the
// scene cache. A scene compile error propagates from `draw` (the shell's failure view).
//
// Comfort: the scene never animates on its own (every frame is drawn at the golden tick, the tick of every scenario
// frame and still; the rules' cycle is judged by the commit). Reduce Motion gives the reduced celebration ramp; Reduce
// Flashing caps the celebration at the reduced ramp and selects the tier glow graph with the shared flash limiter.
//
// Input: canvas touches go to the presenter's `RippleClockworkInteraction` (picking with the drawn snapshot and the
// view size); the panel holds `RippleClockworkInputView` (hardware keys, VoiceOver and Switch Control gears) in a
// shared `SingleViewHost` ("rc.input.host"), with its own interaction of the same level. Every action either produces
// is sent through the `ExperienceActionPort` (the engine supplies the tick); a rule refusal of a play action is turned
// into feedback by `RippleClockworkInteraction.rejected(_:action:state:)` on a copy of the refused play, other
// refusals into words. The latest source to select or preview owns the highlight and the preview; its pending turn
// clears the other's. Both interactions are made again when the shown level changes. The panel also has native
// buttons (identifiers "rc.…": dial and selector steppers, Undo, Redo, Restart, Check, Hint, levels, watching and
// settings), the guide view ("rc.guide", feedback sentence first) and the level list ("rc.levels"). Hints are the
// core's ladder (`hint.next`); the hint sentence of the ladder's level is searched off the main actor.
//
// Probes (FR-R03G0210-004): `RippleClockworkFrameProbes.probes` of the Scene target (probe name → colour class:
// backdrop-top-left and backdrop-bottom-left, `dark`), placed at (0.02, 0.02) and (0.02, 0.98): the lit drawing
// clears black at every tier and the ripple sheet reaches only the right of the frame, so the left edge stays backdrop
// (measured on the iOS 27.2 simulator, R03-G02-10 implement). No probe is declared before the effect scene exists
// or while the lit drawing falls back.
// `probeValues(_:)` gives the core's state for tests as the pairs `level` → "rc-001", `solved` → "false".
//
// No purchase, store, network or clock-driven rule: only presentation reads the event clock (the gesture timeouts).
//
// R03-G04-10 (T-R03G0410-007): adopts the shared lifts L4 (`TierSnapshotCache` keeps the compiled scene per tier),
// L5 (`PuzzleCoreParts` outcome, probe values, status line, clue index and adapter refusal words;
// `PuzzleInputSource`, `PuzzleHintKey`, the `GuideComfort` switches initialiser), L6 (`PuzzleSummaryText`, prefix
// "Ripple Clockwork."), L7 (`WarmProgramSet`), L8 (`LitEffectSlot`, no lit frame required) and L9/L10 (the mirror
// holds a `PuzzleStatusMirror`; the panel is a `PuzzlePanelScaffold` around the dial and selector rows). Every
// identifier, label, button order, summary, probe and GL call stays as it was.
// R03-G04-10 (T-R03G0410-031…033): adopts PuzzleHintSearch, PuzzleMessenger and GuideAcknowledgement.
#if os(iOS)
import Foundation
import RippleClockworkCore
import RippleClockworkScene
import SwiftUI
import UIKit
import VisualCoreEffects
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreUI

/// One phase dial row of the panel: the dial's index, its spoken label, its value and its start step.
struct RippleClockworkDialRow: Equatable, Identifiable {
    /// The dial index, 0 … dials − 1.
    let id: Int
    /// The spoken label, for example "Phase dial 1, circle".
    let label: String
    /// The value, for example "phase step 3 of 16" (with ", pending +k" while a turn is pending).
    let value: String
    /// The dial's start step, sent by the dial's "Start" button.
    let start: Int
}

/// One ratio selector row of the panel: the selector's index, its spoken label and its value.
struct RippleClockworkSelectorRow: Equatable, Identifiable {
    /// The selector index, 0 … selectors − 1.
    let id: Int
    /// The spoken label, for example "Ratio selector 1".
    let label: String
    /// The value, for example "ratio 3, position 2 of 4".
    let value: String
}

/// What the controls show: the latest state the presenter described. The shared status (level, moves, status line,
/// watching position, message, tutorial, clues, hint level, summary) is the shared `PuzzleStatusMirror` (R03-G04-10
/// L9); the dial and selector rows are Ripple's own.
@MainActor
@Observable
final class RippleClockworkMirror {
    /// The shared status the panel's header and shared rows read.
    let status: PuzzleStatusMirror = PuzzleStatusMirror()
    /// The dial rows of the shown level.
    var dials: [RippleClockworkDialRow] = []
    /// The selector rows of the shown level.
    var selectors: [RippleClockworkSelectorRow] = []
}

/// Where an interaction output came from: the shared `PuzzleInputSource` (`.canvas`, `.panel`; R03-G04-10 L5).
typealias RippleClockworkInputSource = PuzzleInputSource

/// The key of a compiled scene: the shown level, the shown dial steps, the shown selector positions and the tier.
struct RippleClockworkSnapshotKey: Hashable {
    /// The level id.
    let levelID: String
    /// The dial steps drawn.
    let dialSteps: [Int]
    /// The selector positions drawn (indices into each selector's allowed ratios).
    let selectors: [Int]
    /// The quality tier, 0 … 3.
    let tier: Int
}

/// One compiled scene: the snapshot, its ripple sheet (nil when it could not be built) and the sheet's refusal.
struct RippleClockworkCompiled {
    /// The scene snapshot.
    let snapshot: ClockSceneSnapshot
    /// The ripple sheet of the same settings, tick and look, or nil.
    let sheet: ClockRippleSheet?
    /// Why the sheet is nil, or nil.
    let sheetReason: String?
}

/// The play and ladder level a hint sentence belongs to: the shared `PuzzleHintKey` (R03-G04-10 L5).
typealias RippleClockworkHintKey = PuzzleHintKey

/// The presenter of Ripple Clockwork (see the file header).
@MainActor
final class RippleClockworkPresenter: ExperiencePresenter {
    /// The pure core this presenter draws.
    typealias Core = RippleClockworkExperienceCore
    /// The rule refusal codes of the game (`r03-g02.<code>`).
    typealias Rule = PuzzleRuleCode<ClockCodes>

    /// The scene tick of every frame: the golden one (0).
    static let sceneTick: Int = ClockGolden.tick
    /// The most cue presentations kept in ``cueLog``.
    static let cueLogLimit: Int = 64
    /// The level count, 100.
    static let levelCount: Int = RippleClockworkExperienceCore.levelNumbers.upperBound
    /// The prefix of every panel identifier: "rc." (the guide's "rc.guide…" and the list's "rc.levels…" share it).
    static let identifierPrefix: String = "rc."
    /// The identifier of the input view's holder.
    static let inputHostIdentifier: String = "rc.input.host"

    /// Whether Reduce Motion is on.
    let reduceMotion: Bool
    /// Whether Reduce Flashing is on.
    let reduceFlashing: Bool
    /// What the controls show.
    let mirror: RippleClockworkMirror = RippleClockworkMirror()
    /// The guide panel (tutorial, idea card, feedback; "rc.guide").
    let guideView: RippleClockworkGuideView = RippleClockworkGuideView()
    /// The level list ("rc.levels").
    let levelListView: RippleClockworkLevelListView =
        RippleClockworkLevelListView(list: ClockLevelList(progress: .fresh), progress: .fresh)
    /// The holder of the panel's input view ("rc.input.host"), swapped per level; the old view's gesture is cancelled.
    let inputHost: SingleViewHost = SingleViewHost(identifier: RippleClockworkPresenter.inputHostIdentifier)
    /// The system flags read for the clues (tests replace it).
    var systemFlags: @MainActor () -> GuideSystemFlags = {
        GuideSystemFlags(differentiateWithoutColor: UIAccessibility.shouldDifferentiateWithoutColor)
    }
    /// The event clock of the gesture timeouts, the `UITouch.timestamp` clock (tests replace it).
    var eventClock: @MainActor () -> Double = { ProcessInfo.processInfo.systemUptime }

    /// The canvas interaction of the shown level; nil before the first core.
    private(set) var canvas: RippleClockworkInteraction?
    /// The level id the interactions belong to.
    private(set) var interactionLevelID: String?
    /// The source that last selected or previewed.
    private(set) var activeSource: RippleClockworkInputSource = .canvas
    /// The latest core seen.
    private(set) var latestCore: RippleClockworkExperienceCore?
    /// The scene cache of ``cacheLevelID``; nil before the first compile and after `shedCaches`.
    private var sceneCache: ClockSceneCache?
    /// The level the scene cache belongs to.
    private var cacheLevelID: String?
    /// The kept compiled scene per tier with its key (the shared `TierSnapshotCache`, R03-G04-10 L4).
    private var scenes: TierSnapshotCache<RippleClockworkSnapshotKey, RippleClockworkCompiled> = TierSnapshotCache()
    /// The compiled scene shown now.
    private(set) var currentCompiled: RippleClockworkCompiled?
    /// The key of ``currentCompiled``.
    private(set) var currentKey: RippleClockworkSnapshotKey?
    /// Scene compilations since creation (tests: a frame without a change compiles nothing).
    var compileCount: Int { scenes.compileCount }
    /// The effect scene around the lit drawing with the key, tier and orbit it holds (the shared `LitEffectSlot`,
    /// R03-G04-10 L8; probes need no lit frame drawn first).
    private let slot: LitEffectSlot<EffectScene, RippleClockworkLitDrawing, RippleClockworkSnapshotKey> =
        LitEffectSlot(requiresLitFrame: false, lit: { RippleClockworkPresentation.litDrawing(of: $0) })
    /// The effect scene around the lit drawing; nil before setup and after teardown.
    var effect: EffectScene? { slot.effect }
    /// The programs compiled in `setup`, released in `teardown` (the shared `WarmProgramSet`, R03-G04-10 L7).
    private var warm: WarmProgramSet = WarmProgramSet()
    /// Why warming a program failed, if it did (the first failure; the lit drawing then falls back on the first
    /// frame).
    var warmFailure: String? { warm.failure }
    /// The port of the controls (set by `makeControls`, `send` and `pointer`).
    private weak var port: ExperienceActionPort?
    /// The tutorial step shown (0 turn, 1 check, 2 order, 3 free, 4 done).
    private(set) var tutorialStep: Int = 0
    /// Levels whose idea card was acknowledged.
    private var dismissedCards: Set<String> = []
    /// The message line and the way the controls send actions (the shared `PuzzleMessenger`, T-R03G0410-032): it
    /// mirrors each message in the panel status, refreshes the guide from the latest core and announces through the
    /// guide view.
    private lazy var messenger: PuzzleMessenger = PuzzleMessenger(
        mirror: { [unowned self] (text: String?) in self.mirror.status.message = text },
        refresh: { [unowned self] in if let core = self.latestCore { self.showGuide(core) } },
        announce: { [unowned self] (text: String) in self.guideView.announce(text) })
    /// The hint sentence, its key and its search off the main actor (the shared `PuzzleHintSearch`, T-R03G0410-031).
    private let hint: PuzzleHintSearch<RippleClockworkHintKey> = PuzzleHintSearch()
    /// The last refusal or announcement, shown until the next accepted action (forwards the messenger's).
    var message: String? { messenger.message }
    /// The hint sentence shown, nil without one (forwards the hint search's).
    var hintText: String? { hint.text }
    /// The solve celebration's clock (the shared `GuideCelebrationClock`, R03-G03-10).
    private var celebration: GuideCelebrationClock = GuideCelebrationClock()
    /// The celebration factor of the last frame (tests).
    private(set) var lastCelebration: Double = 1
    /// The presentations of the refusal cues, oldest first, at most ``cueLogLimit`` (tests and diagnostics).
    private(set) var cueLog: [GuideCuePresentation] = []
    /// The progress the level list shows.
    private var listedProgress: ClockProgress = .fresh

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
    static func shown(_ core: RippleClockworkExperienceCore) -> (level: RippleClockworkLevel,
                                                                 state: RippleClockworkState, watching: Bool) {
        if let watching = core.watchState { return (watching.play.level, watching.play.state, true) }
        return (core.play.level, core.playState, false)
    }

    /// The level number of a catalog id "rc-NNN", or nil.
    static func levelNumber(_ id: String) -> Int? {
        ClockProgress.number(of: id)
    }

    /// The catalog id of level `number`: "rc-" and three digits.
    static func levelID(_ number: Int) -> String {
        ClockProgress.id(of: number)
    }

    /// The tier drawn: the core's, clamped to the look table.
    static func drawTier(_ core: RippleClockworkExperienceCore) -> Int {
        min(max(core.qualityTier, 0), ClockLookTable.standard.tiers.count - 1)
    }

    /// Whether `status` is solved.
    static func isSolved(_ status: ClockStatus) -> Bool {
        if case .solved = status { return true }
        return false
    }

    /// The core's state for tests: `level` → the open level id, `solved` → "true" while the open play is solved.
    static func probeValues(_ core: RippleClockworkExperienceCore) -> [String: String] {
        PuzzleCoreParts.probeValues(levelID: core.levelID, solved: isSolved(core.playState.status))
    }

    /// The outcome in words: "solved", "failed" or "not solved yet".
    static func outcomeText(_ core: RippleClockworkExperienceCore) -> String {
        PuzzleCoreParts.outcomeText(core.outcome)
    }

    /// The control and values of a play action of an interaction (the engine supplies the tick).
    static func control(for move: RippleClockworkAction) -> (control: String, values: [Double]) {
        switch move {
        case .turn(let dial, let by, _): ("dial.turn", [Double(dial), Double(by)])
        case .set(let dial, let step, _): ("dial.set", [Double(dial), Double(step)])
        case .shift(let selector, let by, _): ("selector.shift", [Double(selector), Double(by)])
        case .undo: ("play.undo", [])
        case .redo: ("play.redo", [])
        case .restart: ("play.restart", [])
        case .commit: ("play.commit", [])
        }
    }

    /// The panel identifier of element `name`: "rc." and the name.
    static func identifier(_ name: String) -> String {
        identifierPrefix + name
    }

    /// The spoken label of dial `dial`: "Phase dial d" with the dial's clue shape when it has one.
    static func dialLabel(_ dial: Int) -> String {
        var text: String = "Phase dial \(dial + 1)"
        if let clue = ClockClueSet.gear(dial: dial) { text += ", " + clue.name }
        return text
    }

    /// The spoken label of selector `selector`: "Ratio selector k".
    static func selectorLabel(_ selector: Int) -> String {
        "Ratio selector \(selector + 1)"
    }

    // MARK: Scene

    /// The compiled scene of `level` at `settings` and `tier`: the kept one of that tier when its key matches, else a
    /// cache snapshot and a new sheet (the cache is made again for another level).
    private func compiled(_ level: RippleClockworkLevel, settings: ClockSettings,
                          tier: Int) throws -> RippleClockworkCompiled {
        let key: RippleClockworkSnapshotKey = RippleClockworkSnapshotKey(levelID: level.id,
                                                                         dialSteps: settings.dialSteps,
                                                                         selectors: settings.ratioIndices, tier: tier)
        return try scenes.value(key: key, tier: tier) {
            var cache: ClockSceneCache = (cacheLevelID == level.id ? sceneCache : nil) ?? ClockSceneCache(level: level)
            // Released while the local copy mutates, so the cache's dictionaries are not copied.
            sceneCache = nil
            defer {
                sceneCache = cache
                cacheLevelID = level.id
            }
            let snapshot: ClockSceneSnapshot = try cache.snapshot(settings: settings, tick: Self.sceneTick, tier: tier)
            let look: ClockLook = ClockLookTable.standard.tiers[tier]
            var sheet: ClockRippleSheet?
            var reason: String?
            do {
                sheet = try ClockRippleSheet.build(level: level, settings: settings, tick: snapshot.tick, look: look,
                                                   snapshot: snapshot)
            } catch {
                reason = "sheet: \(error)"
            }
            return RippleClockworkCompiled(snapshot: snapshot, sheet: sheet, sheetReason: reason)
        }
    }

    /// The panel's input view shown, nil before the first level.
    private var inputView: RippleClockworkInputView? { inputHost.shown as? RippleClockworkInputView }

    /// The interaction that last selected or previewed: the panel's input view's or the canvas'.
    private var activeInteraction: RippleClockworkInteraction? {
        if activeSource == .panel, let view = inputView { return view.interaction }
        return canvas
    }

    /// Brings the interactions, the shown scene and the input view in line with `core`: new interactions when the
    /// shown level changed, then the scene at the preview settings (compiled only when its key changed).
    @discardableResult
    private func refreshScene(_ core: RippleClockworkExperienceCore) throws -> RippleClockworkCompiled {
        let shown = Self.shown(core)
        let tier: Int = Self.drawTier(core)
        if interactionLevelID != shown.level.id || canvas == nil {
            let base: RippleClockworkCompiled = try compiled(shown.level, settings: shown.state.settings, tier: tier)
            let interaction: RippleClockworkInteraction = RippleClockworkInteraction(level: shown.level,
                                                                                     snapshot: base.snapshot)
            canvas = interaction
            // Set before the swap: the old view's cancelled gesture is delivered back into this method.
            interactionLevelID = shown.level.id
            let view: RippleClockworkInputView = RippleClockworkInputView(interaction: interaction) {
                [weak self] (output: ClockInteractionOutput) in
                self?.deliver(output, from: .panel)
            }
            inputHost.install(view, cancel: { (old: UIView) in (old as? RippleClockworkInputView)?.cancelGesture() })
            activeSource = .canvas
            slot.drawnOrbit = nil
        }
        let settings: ClockSettings = shown.watching ? shown.state.settings
            : (activeInteraction?.previewSettings(shown.state) ?? shown.state.settings)
        let made: RippleClockworkCompiled = try compiled(shown.level, settings: settings, tier: tier)
        currentCompiled = made
        currentKey = RippleClockworkSnapshotKey(levelID: shown.level.id, dialSteps: settings.dialSteps,
                                                selectors: settings.ratioIndices, tier: tier)
        inputView?.update(snapshot: made.snapshot, state: shown.state, tick: shown.state.lastTick)
        return made
    }

    /// The comfort settings of `settings` under this presenter's switches and the system flags.
    private func comfort(_ settings: GuideSettings) -> GuideComfort {
        GuideComfort(settings: settings, reduceMotion: reduceMotion, reduceFlashing: reduceFlashing,
                     system: systemFlags())
    }

    // MARK: ExperiencePresenter: GPU

    /// Compiles the six lit programs through the registry's cache and sets the effect scene up when a scene is already
    /// known. A program that fails is recorded in ``warmFailure``; the lit drawing then takes its unlit fallback.
    func setup(_ context: RenderContext) throws {
        let sources: [(name: String, source: () throws -> LitProgramSource)] =
            RippleClockworkShaders.classOrder.map { (partClass: ClockPartClass) in
                (name: "\(partClass)", source: { () throws -> LitProgramSource in
                    try LitProgramSource(vertex: RippleClockworkShaders.vertex,
                                         fragment: RippleClockworkShaders.expandedFragment(partClass: partClass),
                                         vertexName: RippleClockworkShaders.vertexName,
                                         fragmentName: RippleClockworkShaders.fragmentName(partClass: partClass))
                })
            }
        warm.warm(sources, registry: context.resources)
        if try !slot.setUpAgain(context), let compiled = currentCompiled, let core = latestCore {
            _ = try makeEffect(compiled, tier: Self.drawTier(core), context: context)
        }
    }

    /// Follows the new drawable size.
    func resize(_ context: RenderContext) {
        slot.resize(context)
    }

    /// The effect scene around a new lit drawing of `compiled` at `tier`'s look, set up on `context`.
    private func makeEffect(_ compiled: RippleClockworkCompiled, tier: Int,
                            context: RenderContext) throws -> EffectScene {
        try slot.install(key: currentKey, tier: tier, context: context) {
            try RippleClockworkPresentation.scene(snapshot: compiled.snapshot, sheet: compiled.sheet, tier: tier,
                                                  reduceFlashing: reduceFlashing, sheetReason: compiled.sheetReason)
        }
    }

    /// The lit drawing inside the effect scene, nil without one.
    var drawing: RippleClockworkLitDrawing? { slot.drawing }

    /// Draws the shown play of `core` at the core's tier (see the file header).
    func draw(_ core: RippleClockworkExperienceCore, tier: Int, context: RenderContext, frame: FrameInfo) throws {
        follow(core)
        let compiled: RippleClockworkCompiled = try refreshScene(core)
        let drawTier: Int = Self.drawTier(core)
        let scene: EffectScene = try slot.effect ?? makeEffect(compiled, tier: drawTier, context: context)
        guard let lit = RippleClockworkPresentation.litDrawing(of: scene) else { return }
        if slot.drawnKey != currentKey {
            lit.update(snapshot: compiled.snapshot, sheet: compiled.sheet, sheetReason: compiled.sheetReason)
            slot.drawnKey = currentKey
        }
        if slot.drawnTier != drawTier {
            RippleClockworkPresentation.apply(ClockLookTable.standard.tiers[drawTier], reduceFlashing: reduceFlashing,
                                              to: scene)
            slot.drawnTier = drawTier
        }
        if let canvas, slot.drawnOrbit != canvas.orbit {
            lit.camera = canvas.camera
            slot.drawnOrbit = canvas.orbit
        }
        let shown = Self.shown(core)
        var gear: Int?
        if !shown.watching, let selection = activeInteraction?.selection,
           shown.level.gears.indices.contains(selection) {
            gear = selection
        }
        lit.setHighlight(gear: gear, gain: RippleClockworkInputSettings.standard.highlightGain)
        lit.setClues(level: shown.level, on: comfort(core.settings).clues)
        lastCelebration = celebrationFactor(shown.state, time: frame.time)
        lit.setCelebration(factor: lastCelebration)
        advanceGestureClocks()
        try scene.render(context, frame: frame)
    }

    /// The celebration glow of `state` at frame time `time`: 1 unless solved; from the first frame that shows a solve,
    /// the shared `GuideCelebrationClock` (the reduced ramp under Reduce Motion or Reduce Flashing).
    private func celebrationFactor(_ state: RippleClockworkState, time: Double) -> Double {
        celebration.factor(solved: Self.isSolved(state.status), fingerprint: state.fingerprint, time: time,
                           reduced: reduceMotion || reduceFlashing)
    }

    /// Advances both interactions' gesture timeouts to the event clock.
    private func advanceGestureClocks() {
        let now: Double = eventClock()
        guard now.isFinite else { return }
        inputView?.time(now: now)
        if let output = canvas?.time(now: now), !Self.isQuiet(output) { deliver(output, from: .canvas) }
    }

    /// Tears the effect scene and the lit drawing down (every buffer, program and target, the unlit fallback's too),
    /// releases the warmed programs and drops the drawing.
    func teardown(_ context: RenderContext) {
        slot.teardown(context)
        warm.release(context.resources)
    }

    /// Releases the drawing's meshes (rebuilt from the kept scene on the next frame), drops the kept scenes of every
    /// tier but the shown one and the scene cache (made again at the next compile).
    func shedCaches() {
        slot.shed()
        scenes.keepOnly(tier: currentKey?.tier)
        sceneCache = nil
        cacheLevelID = nil
    }

    /// The probes of a drawn frame: `RippleClockworkFrameProbes.frameProbes` (the two left backdrop corners, `dark`:
    /// the lit drawing clears black at every tier and the ripple sheet reaches only the right of the frame); none
    /// before the effect scene exists (before setup or the first frame) or while the lit drawing falls back to the
    /// unlit picture. They do not depend on pixels read back or on the core.
    func probes(_ core: RippleClockworkExperienceCore) -> [FrameProbe] {
        guard slot.probesAllowed else { return [] }
        return RippleClockworkFrameProbes.frameProbes
    }

    // MARK: State in words

    /// Takes `core` in: the level list, the tutorial step and the hint follow it.
    private func follow(_ core: RippleClockworkExperienceCore) {
        latestCore = core
        tutorialStep = max(tutorialStep, core.progress.tutorialStep)
        if listedProgress != core.progress {
            listedProgress = core.progress
            levelListView.update(ClockLevelList(progress: core.progress), progress: core.progress)
        }
        hint.follow(current: Self.currentHintKey(core))
    }

    /// The play and ladder level the hint of `core` belongs to (nil while watching or at ladder level 0).
    private static func currentHintKey(_ core: RippleClockworkExperienceCore) -> RippleClockworkHintKey? {
        guard core.watchState == nil, core.hintLevel > 0 else { return nil }
        return RippleClockworkHintKey(fingerprint: core.playState.fingerprint, level: core.hintLevel)
    }

    /// The dial and selector rows of the shown play, with the active interaction's pending turn.
    private func rows(_ core: RippleClockworkExperienceCore) -> (dials: [RippleClockworkDialRow],
                                                                selectors: [RippleClockworkSelectorRow]) {
        let shown = Self.shown(core)
        let settings: ClockSettings = shown.state.settings
        let pending: ClockPendingTurn? = shown.watching ? nil : activeInteraction?.pending
        var dials: [RippleClockworkDialRow] = []
        for (index, dial) in shown.level.dials.enumerated() {
            let step: Int = settings.dialSteps.indices.contains(index) ? settings.dialSteps[index] : dial.start
            var value: String = "phase step \(step + 1) of \(dial.steps)"
            if let pending, pending.dial == index {
                value += pending.steps > 0 ? ", pending +\(pending.steps)" : ", pending \u{2212}\(-pending.steps)"
            }
            dials.append(RippleClockworkDialRow(id: index, label: Self.dialLabel(index), value: value,
                                                start: dial.start))
        }
        var selectors: [RippleClockworkSelectorRow] = []
        for (index, selector) in shown.level.ratios.enumerated() {
            let position: Int = settings.ratioIndices.indices.contains(index) ? settings.ratioIndices[index]
                : selector.start
            var value: String = "position \(position + 1) of \(selector.allowed.count)"
            if selector.allowed.indices.contains(position) {
                value = "ratio \(selector.allowed[position]), " + value
            }
            selectors.append(RippleClockworkSelectorRow(id: index, label: Self.selectorLabel(index), value: value))
        }
        return (dials, selectors)
    }

    /// The state in words: "Ripple Clockwork. Level n of 100, rc-00n.", watching, every dial's step and every
    /// selector's ratio, the moves, the outcome and the status sentence, then the tutorial instruction, the hint and
    /// the last message. Also refreshes the panel and the guide.
    func describe(_ core: RippleClockworkExperienceCore) -> String {
        follow(core)
        _ = try? refreshScene(core)
        let shown = Self.shown(core)
        let number: Int = Self.levelNumber(core.levelID) ?? 0
        let listed = rows(core)
        let sentence: String? = RippleClockworkCore.ClockFeedback.sentence(for: shown.state.status)
        let solved: Bool = Self.isSolved(shown.state.status)
        let status: PuzzleStatusMirror = mirror.status
        status.levelNumber = number
        status.levelText = "Level \(number) of \(Self.levelCount)"
        status.movesText = "Moves \(shown.state.movesSpent) of \(shown.level.budget)"
        status.solved = solved
        status.statusText = PuzzleCoreParts.statusText(sentence: sentence, solved: solved)
        status.message = message
        status.watchText = core.watchText
        status.hasKept = core.keptSolution(level: core.levelID) != nil
        status.tutorialOn = core.settings.tutorial
        status.hintLevel = core.hintLevel
        status.clues = PuzzleCoreParts.cluesIndex(core.settings.clues)
        if mirror.dials != listed.dials { mirror.dials = listed.dials }
        if mirror.selectors != listed.selectors { mirror.selectors = listed.selectors }
        let instruction: String? = ClockTutorial.instruction(progress: ClockTutorial.restore(step: tutorialStep),
                                                             levelID: core.levelID, enabled: core.settings.tutorial)
        let watch: (level: String, step: String)? = core.watchState.flatMap { (watching: ClockWatching) in
            core.watchText.map { (level: watching.level, step: $0) }
        }
        let readings: [(label: String, value: String)] = listed.dials.map { (label: $0.label, value: $0.value) }
            + listed.selectors.map { (label: $0.label, value: $0.value) }
        let text: String = PuzzleSummaryText.compose(
            prefix: "Ripple Clockwork.", levelNumber: number, levelCount: Self.levelCount, levelID: core.levelID,
            watch: watch, readings: readings, moves: shown.state.movesSpent, budget: shown.level.budget,
            outcome: PuzzleCoreParts.outcomeText(core.outcome), sentence: sentence, tutorial: instruction,
            hint: hintText, message: message)
        status.summary = text
        showGuide(core)
        return text
    }

    /// The status line: "Solved. <sentence>" while solved, the sentence otherwise, "Playing" without one (the shared
    /// `PuzzleCoreParts.statusText`).
    static func statusText(sentence: String?, solved: Bool) -> String {
        PuzzleCoreParts.statusText(sentence: sentence, solved: solved)
    }

    /// Shows the guide: the feedback (the last message, the hint, the watching text or the status sentence), over
    /// the idea card and the tutorial instruction.
    private func showGuide(_ core: RippleClockworkExperienceCore) {
        let enabled: Bool = core.settings.tutorial
        let instruction: String? = ClockTutorial.instruction(progress: ClockTutorial.restore(step: tutorialStep),
                                                             levelID: core.levelID, enabled: enabled)
        var card: String?
        if !dismissedCards.contains(core.levelID) {
            card = ClockTutorial.ideaCard(levelID: core.levelID, progress: core.progress, enabled: enabled)
        }
        let status: String? = RippleClockworkCore.ClockFeedback.sentence(for: Self.shown(core).state.status)
        let feedback: String? = message ?? hintText ?? core.watchText ?? status
        guideView.hintLevel = core.hintLevel
        guideView.show(instruction: instruction, card: card, feedback: feedback)
    }

    // MARK: Controls

    /// The panel: the native buttons (sent through ``send(_:_:port:explainPlayRefusal:)``), the guide, the input view
    /// and the level list, each UIKit view wrapped with the shared `HostedUIView`.
    func makeControls(_ port: ExperienceActionPort) -> AnyView {
        self.port = port
        return AnyView(RippleClockworkControls(mirror: mirror, guideView: guideView, inputHost: inputHost,
                                               levelListView: levelListView,
                                               sendAction: { [weak self] (control: String, values: [Double]) in
                                                   self?.send(control, values, port: port)
                                               },
                                               hintAction: { [weak self] in self?.requestHint() }))
    }

    /// Canvas gestures turn dials.
    var gestureActions: Set<String> { ["dial.turn"] }

    /// The native controls send every declared control.
    var nativeActions: Set<String> { Set(Core.actionIDs) }

    /// Routes a canvas touch through the canvas interaction with the shown snapshot and the view size in points.
    /// Nothing happens before the first core.
    func pointer(_ event: PointerEvent, viewSize: Vec2, port: ExperienceActionPort) {
        self.port = port
        guard let core = latestCore, let compiled = currentCompiled else { return }
        let state: RippleClockworkState = Self.shown(core).state
        guard let output = canvas?.handle(event, viewport: viewSize, snapshot: compiled.snapshot, state: state,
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
    private static func isQuiet(_ output: ClockInteractionOutput) -> Bool {
        output.actions.isEmpty && !output.cameraChanged && output.feedback.isEmpty
    }

    /// Handles one interaction output from `source`: a pending turn clears the other source's, the source becomes
    /// the active one when it selects or previews, every action is sent, every piece of feedback is shown.
    func deliver(_ output: ClockInteractionOutput, from source: RippleClockworkInputSource) {
        if output.pending != nil, let core = latestCore {
            let state: RippleClockworkState = Self.shown(core).state
            switch source {
            case .canvas: inputView?.perform(.clearPending)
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
            refreshRows(core)
            showGuide(core)
        }
    }

    /// Refreshes the panel rows after an interaction output (a pending turn changes a dial's value without an
    /// accepted action, so the shell does not describe the core then).
    private func refreshRows(_ core: RippleClockworkExperienceCore) {
        let listed = rows(core)
        if mirror.dials != listed.dials { mirror.dials = listed.dials }
        if mirror.selectors != listed.selectors { mirror.selectors = listed.selectors }
    }

    /// The interaction's feedback for a refused play action: the refused play is copied from the latest core and
    /// asked once more, which gives the typed refusal. Nil for a refusal that is not the play's.
    private func rejection(_ result: ActionResult, move: RippleClockworkAction,
                           source: RippleClockworkInputSource) -> ClockInteractionOutput? {
        guard case .rejected(.rule(let code)) = result, let core = latestCore, core.watchState == nil,
              code.hasPrefix(ClockCodes.codePrefix + ".") else { return nil }
        var copy: RippleClockworkPlay = core.play
        guard case .failure(let refused) = copy.apply(move) else { return nil }
        let interaction: RippleClockworkInteraction? = source == .panel ? inputView?.interaction : canvas
        return interaction?.rejected(refused, action: move, state: core.playState)
    }

    /// Shows the announcements of `feedback` and logs the cue presentations.
    private func present(_ feedback: [RippleClockworkScene.ClockFeedback]) {
        let settings: GuideSettings = latestCore?.settings ?? .standard
        for item in feedback {
            switch item {
            case .cue(let cue, gear: _):
                cueLog.append(ClockComfortMapping.cue(cue, comfort: comfort(settings)))
                if cueLog.count > Self.cueLogLimit { cueLog.removeFirst(cueLog.count - Self.cueLogLimit) }
            case .announce(let text):
                say(text)
            }
        }
    }

    /// Shows and announces `text` as the message, then refreshes the guide (the shared `PuzzleMessenger`).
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
                              refusal: { (result: ActionResult) in
                                  self.refusalText(result, control: control, values: values,
                                                   explainPlayRefusal: explainPlayRefusal)
                              })
    }

    /// The words of a refusal that the play's own feedback does not cover; nil for a play rule's refusal of an
    /// interaction's action.
    private func refusalText(_ result: ActionResult, control: String, values: [Double],
                             explainPlayRefusal: Bool) -> String? {
        guard case .rejected(let rejection) = result else { return nil }
        guard case .rule(let code) = rejection else { return SceneAnnouncements.notPossible }
        let adapter: String? = PuzzleCoreParts.refusalText(code: code, codes: ClockCodes.self,
                                                           notPossible: SceneAnnouncements.notPossible) {
            guard let core = latestCore, let value = values.first, value.isFinite,
                  case .failure(let refusal) = core.progress.open(Self.levelID(Int(value))) else { return nil }
            return refusal.text
        }
        if let adapter { return adapter }
        // A play rule's refusal is announced by the interaction's feedback when it came from one; a panel button gets
        // the same words here.
        if control.hasPrefix("dial.") || control.hasPrefix("selector.") || control.hasPrefix("play.") {
            guard explainPlayRefusal else { return nil }
            let amount: Double = values.count > 1 ? values[1] : 0
            return latestCore.map { (core: RippleClockworkExperienceCore) -> String in
                Self.playRefusalText(code, status: core.playState.status, shiftBy: amount)
            }
        }
        return SceneAnnouncements.notPossible
    }

    /// The words of a play rule refusal code `r03-g02.<reason>`; `shiftBy` picks the faster or slower text of a
    /// selector at its end.
    static func playRefusalText(_ code: String, status: ClockStatus, shiftBy: Double) -> String {
        let raw: String = String(code.dropFirst(ClockCodes.codePrefix.count + 1))
        switch RejectReason(rawValue: raw) {
        case .budgetExhausted?: return SceneAnnouncements.noMovesLeft
        case .levelEnded?:
            if case .failed = status { return SceneAnnouncements.outOfMoves }
            return SceneAnnouncements.solved
        case .nothingToUndo?: return SceneAnnouncements.nothingToUndo
        case .nothingToRedo?: return SceneAnnouncements.nothingToRedo
        case .ratioOutOfRange?:
            return shiftBy > 0 ? RippleClockworkInteraction.noFasterRatio : RippleClockworkInteraction.noSlowerRatio
        default: return SceneAnnouncements.notPossible
        }
    }

    // MARK: Tutorial and hints

    /// The tutorial's events (R03-G02-07): an accepted turn, set or shift completes step 0; a solve of rc-001 step 1;
    /// a solve of rc-002 step 2.
    private func advanceTutorial(after control: String) {
        guard let core = latestCore else { return }
        if control == "dial.turn" || control == "dial.set" || control == "selector.shift", tutorialStep == 0 {
            tutorialStep = 1
        }
        if control == "play.commit", Self.isSolved(core.playState.status) {
            if core.levelID == "rc-001", tutorialStep == 1 { tutorialStep = 2 }
            if core.levelID == "rc-002", tutorialStep == 2 { tutorialStep = 3 }
        }
    }

    /// The guide's acknowledge button: hides the idea card shown, else acknowledges the tutorial's last step.
    func acknowledge() {
        guard let core = latestCore else { return }
        let card: String? = ClockTutorial.ideaCard(levelID: core.levelID, progress: core.progress,
                                                   enabled: core.settings.tutorial)
        switch GuideAcknowledgement.decide(cardShown: card != nil, cardDismissed: dismissedCards.contains(core.levelID),
                                           tutorialStep: tutorialStep) {
        case .dismissCard:
            dismissedCards.insert(core.levelID)
        case .finishTutorial:
            tutorialStep = 4
        case .nothing:
            say(RippleClockworkCore.ClockFeedback.nothingToAcknowledge)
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
        let play: RippleClockworkPlay = core.play
        let ladderLevel: Int = key.level
        hint.request(key: key, search: {
            RippleClockworkCore.ClockFeedback.hint(level: play.level, play: play, ladderLevel: ladderLevel).text
        }, shown: { [weak self] in
            guard let self, let core = self.latestCore else { return }
            self.showGuide(core)
        })
    }
}

/// The control panel of Ripple Clockwork: labelled buttons only (no segmented picker), each with a fixed
/// accessibility identifier "rc.<name>", then the guide, the input view and the level list.
struct RippleClockworkControls: View {
    /// What the panel shows.
    let mirror: RippleClockworkMirror
    /// The guide view.
    let guideView: RippleClockworkGuideView
    /// The holder of the input view.
    let inputHost: SingleViewHost
    /// The level list.
    let levelListView: RippleClockworkLevelListView
    /// Sends a control with its values through the presenter.
    let sendAction: (String, [Double]) -> Void
    /// Asks the presenter for the next hint.
    let hintAction: () -> Void

    /// The panel: the shared `PuzzlePanelScaffold` (R03-G04-10 L10) with the header, the dial and selector rows, the
    /// shared rows (Undo … Check; Hint, Previous level, Next level; watching; Tutorial, Clues) and the hosted guide,
    /// input view and level list, which carry their own identifiers ("rc.guide", "rc.input.host", "rc.levels").
    var body: some View {
        PuzzlePanelScaffold(mirror: mirror.status, identifier: { RippleClockworkPresenter.identifier($0) },
                            hasHint: true, tagsHostedViews: false, levelCount: RippleClockworkPresenter.levelCount,
                            send: sendAction, hint: hintAction, guide: HostedUIView(guideView),
                            input: HostedUIView(inputHost), levels: HostedUIView(levelListView)) {
            ForEach(mirror.dials) { (row: RippleClockworkDialRow) in dialRow(row) }
            ForEach(mirror.selectors) { (row: RippleClockworkSelectorRow) in selectorRow(row) }
        }
    }

    /// One dial: its reading element `dial.N` (label and "phase step s of n"), then −, + and Start.
    private func dialRow(_ dial: RippleClockworkDialRow) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("\(dial.label): \(dial.value)")
                .accessibilityLabel(dial.label)
                .accessibilityValue(dial.value)
                .accessibilityIdentifier(RippleClockworkPresenter.identifier("dial.\(dial.id)"))
            row {
                button("Turn \(dial.label) back", "dial.\(dial.id).minus", title: "\u{2212}") {
                    sendAction("dial.turn", [Double(dial.id), -1])
                }
                button("Turn \(dial.label) forward", "dial.\(dial.id).plus", title: "+") {
                    sendAction("dial.turn", [Double(dial.id), 1])
                }
                button("Set \(dial.label) to its start", "dial.\(dial.id).start", title: "Start") {
                    sendAction("dial.set", [Double(dial.id), Double(dial.start)])
                }
            }
        }
    }

    /// One selector: its reading element `selector.K` (label and "ratio q, position p of n"), then Slower and Faster.
    private func selectorRow(_ selector: RippleClockworkSelectorRow) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("\(selector.label): \(selector.value)")
                .accessibilityLabel(selector.label)
                .accessibilityValue(selector.value)
                .accessibilityIdentifier(RippleClockworkPresenter.identifier("selector.\(selector.id)"))
            row {
                button("Shift \(selector.label) slower", "selector.\(selector.id).minus", title: "Slower") {
                    sendAction("selector.shift", [Double(selector.id), -1])
                }
                button("Shift \(selector.label) faster", "selector.\(selector.id).plus", title: "Faster") {
                    sendAction("selector.shift", [Double(selector.id), 1])
                }
            }
        }
    }

    /// A row of buttons, a column at accessibility text sizes.
    private func row<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        PuzzlePanelRow(content)
    }

    /// The shared `PuzzlePanelButton` with accessibility label `label`, identifier "rc.<name>" and visible `title`
    /// (the label when nil).
    private func button(_ label: String, _ name: String, title: String? = nil,
                        action: @escaping () -> Void) -> some View {
        PuzzlePanelButton(label, identifier: RippleClockworkPresenter.identifier(name), title: title, action: action)
    }
}

/// The lit drawing reports its fallback and releases its GPU objects for the shared `LitEffectSlot` (R03-G04-10 L8).
extension RippleClockworkLitDrawing: LitFallbackReporting {}
#endif
