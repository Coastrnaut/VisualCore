// PolarWaveglassPresenter — feature R03-G09-10 T-R03G0910-023 (agent D) (FR-R03G0910-002, 004, research R7; plan
// "Context lifecycle"; contract specs/r03-g09-10-implementation-lock-and-device-read/contracts/api.md). The adapter
// of Polar Waveglass to the shared experience host, in the shape of Phase Prism's presenter (R03-G08-10) and written
// on the shared presenter pieces only: R03-G04-10's `TierSnapshotCache`, `PuzzleCoreParts`, `PuzzleSummaryText`,
// `WarmProgramSet`, `LitEffectSlot`, `PuzzleStatusMirror`, `PuzzlePanelScaffold`, `PuzzleMessenger` and
// `PuzzleHintSearch`, R03-G05-10's P6 … P8 (`QualityTierReading.drawTier`, `PuzzleHintSearch.requestNext`,
// `PuzzleGuideText.show`, `CueLog`, `PuzzleStatusMirror.fill`), R03-G06-10's Q1 … Q8 (`GuideTutorialState`,
// `LevelSceneCacheSlot`, `SingleViewHost.installInput`, `PuzzleMessenger.sendMoves`, `PuzzleCoreParts.refusedCopy`,
// `PuzzleCoreParts.index` and `presenterRefusal`, `LevelListView.follow`, `PuzzleGuideWiring`) and R03-G07-10's B1
// (`LitEffectSlot.dropIfLevelChanged`, `syncMesh`, `syncTier`, `syncOrbit` and `renderNoting`). It adds no rule, look
// or shader: it routes the R03-G09-04 … 09 pieces.
//
// Drawing: the shown play is the open level's play, or the watched copy while watching. The presenter keeps a
// `PolarSceneSnapshot` of the shown level at the shown setting (the pending step of the active interaction previewed,
// `PolarWaveglassInteraction.previewSetting`) and tier `core.drawTier`, in a `TierSnapshotCache` whose key is the
// level and the setting: the scene compiler reads only the level, the setting and the tier, and the selection, the
// pending step and the highlight are uniforms or decide the setting, so a key that differs only in them compiles
// nothing (the slot's drawn key holds all of level, setting, selection, pending step, highlight and tier). One
// snapshot is kept per tier; the `PolarSceneCache` it is made from lives in a `LevelSceneCacheSlot` and is made again
// when the shown level changes. That snapshot feeds the picking of both interactions and the panel's input view. The
// frame is drawn by `PolarWaveglassLitDrawing` inside the shared `EffectScene`
// (`effectScene(level:setting:look:palette:variety:reduceFlashing:)`, the palette `WaveglassPalette(name:)` and the
// variety `WaveglassVariety(entry:)` of the level's curriculum entry: the level and the core carry neither) held by a
// `LitEffectSlot` (`requiresLitFrame` true), through the five B1 steps: another level drops the effect scene
// (`dropIfLevelChanged`: the drawing is bound to one level, one palette and one variety), a changed setting is handed
// over with `update(setting:)` (`syncMesh`), a changed tier with `applyVaried(_:reduceFlashing:to:)` (`syncTier`:
// look, uniforms and the glow graph with the level's bloom kept), the camera is the canvas interaction's bounded
// orbit (`syncOrbit`), then the uniforms (Reduce Motion, the highlight with
// `PolarInputSettings.standard.highlightGain`, the clues of `GuideComfort`, the beat — the frame index, held at 0
// under Reduce Motion by `PolarComfortMapping.beat` — and the solve celebration of the shared
// `GuideCelebrationClock`) and the render that notes the frame and refreshes the guide when the fallback state flips
// (`renderNoting`).
//
// Lifecycle: `setup` compiles the seventeen lit programs (`PolarWaveglassShaders.programOrder`: the backdrop, frame,
// shards, disk, lenses, gates and rim classes, the four highlight variants and the six clue variants) through the
// registry's program cache with a `WarmProgramSet`, so the first frame finds them cached, and sets the effect scene
// up again (or makes it, when a snapshot is already known: the shell describes the prepared core before the host
// exists). A lit program that fails is the lit drawing's own fail-closed fallback: it sets `fallbackReason` and hands
// drawing to `PolarWaveglassGeometryDrawing` (the unlit R03-G09-04 picture); no probe is declared then and the guide
// notes it while clues are on (`PolarComfortMapping.notice`). Tests force it through the drawing's seams (``drawing``
// → `failAfterBuildsForTesting` or `failSetupForTesting`). `teardown` tears the effect scene down (every buffer,
// program and target, the fallback's too), releases the warmed programs and drops the drawing; the next `setup` or
// frame builds it again. `shedCaches` (the memory warning) releases the drawing's GPU objects (`releaseGPU`, rebuilt
// from its CPU state on the next frame), drops the kept snapshots of every other tier and the scene cache
// (`LevelSceneCacheSlot.drop()`). A scene compile error propagates from `draw` (the shell's failure view).
//
// Input: canvas touches go to the presenter's `PolarWaveglassInteraction` (a value, held as a `var`; picking with the
// kept snapshot and the view size); the panel holds `PolarWaveglassInputView` (hardware keys, VoiceOver and Switch
// Control dials, crests, gates and shards) in a shared `SingleViewHost` ("pw.input.host", installed with
// `installInput`), with its own interaction of the same level. Every action either produces is sent through the
// `ExperienceActionPort` (the engine supplies the tick) by `PuzzleMessenger.sendMoves`; a rule refusal of a play
// action is turned into feedback by `PolarWaveglassInteraction.rejected(_:action:play:)` with the refusal of a copy
// of the refused play (`PuzzleCoreParts.refusedCopy`), other refusals into words
// (`PuzzleCoreParts.presenterRefusal`, the play's through `PolarWaveglassInputMap.refusalText`). The latest source to
// select or preview a step owns the highlight and the preview. Both interactions are made again when the shown level
// changes.
//
// Panel: the shared `PuzzlePanelScaffold` (identifiers "pw.…": level, moves (the budget), status, message, the shared
// Undo, Redo, Restart, Check ("pw.commit"), Hint, level, watching and settings buttons) with Polar Waveglass's rows:
// per lens its reading ("pw.lens.i": "petals …; amplitude …; twist …", each `PolarWaveglassInputMap.dialValue`), the
// lens picker (one button per lens, "pw.choose-lens.i", label "Choose Lens <i + 1>"), the dial picker (one button per
// dial, "pw.choose-dial.petals", "pw.choose-dial.amplitude", "pw.choose-dial.twist"; labelled buttons, no segmented
// picker), the choice ("pw.picked": "Nothing chosen", "Lens 1", "Twist" or "Lens 1 twist"), Step − ("pw.step-minus":
// `polar.<dial> [i, −1]` of the chosen lens and dial) and Step + ("pw.step-plus": `[i, 1]`), then per crest, gate and
// shard its reading ("pw.crest.c", "pw.gate.g", "pw.shard.s"). Then the guide view ("pw.guide", feedback sentence
// first, the clue-fallback note), the input host and the level list ("pw.levels"). Nothing is chosen at the opening
// or on another level. The pickers' choice follows the interactions too: a dial an interaction selects becomes the
// chosen lens and dial, so the step buttons act on what was chosen last by any source. Hints are the core's ladder
// (`hint.next`); the hint sentence of the ladder's level is searched off the main actor.
//
// Words: the summary (`PuzzleSummaryText`, prefix "Polar Waveglass.") reads every lens dial (label and value at the
// shown play's setting), then every crest, gate and shard of the snapshot of that setting (the accessibility readings
// of `PolarWaveglassInputMap.controls`), then the moves, the outcome and `PolarGuideFeedback.sentence`.
//
// Probes (FR-R03G0910-004): `PolarWaveglassFrameProbes.frameProbes` of the Scene target (backdrop-top-left and
// backdrop-bottom-left, `dark`): the lit drawing clears black and its backdrop is dark at every tier. None before a
// frame of the lit drawing has been drawn or while it falls back (`LitEffectSlot.probesAllowed`). `probeValues(_:)`
// gives the core's state for tests as the pairs `level` → "pw-001", `solved` → "false".
//
// No purchase, store, network or clock-driven rule: only presentation reads the event clock (the gesture timeouts).
#if os(iOS)
import Foundation
import PolarWaveglassCore
import PolarWaveglassScene
import SwiftUI
import UIKit
import VisualCoreEffects
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreUI

/// One reading row of the panel or the summary: a lens, a crest, a gate or a shard.
struct PolarWaveglassReadingRow: Equatable, Identifiable {
    /// The index within its kind (lens i, crest c, gate g, shard s).
    let id: Int
    /// The spoken label, for example "Lens 1", or the input map's crest, gate or shard label.
    let label: String
    /// The reading without its label, for example "petals 1, fixed; amplitude 2, fixed; twist 2, 30°, adjustable".
    let value: String
    /// Whether a dial of the lens can be turned; false for a crest, a gate or a shard. A lens without a turning dial
    /// may still be chosen: a step answers with its refusal.
    let adjustable: Bool
}

/// The readings of one shown play: lenses, crests, gates, shards.
struct PolarWaveglassRows: Equatable {
    /// The lens rows, lens order.
    var lenses: [PolarWaveglassReadingRow] = []
    /// The crest rows, ascending spoke order.
    var crests: [PolarWaveglassReadingRow] = []
    /// The gate rows, level order.
    var gates: [PolarWaveglassReadingRow] = []
    /// The shard rows, level order.
    var shards: [PolarWaveglassReadingRow] = []
}

/// What the controls show: the shared status lines plus Polar Waveglass's lens, crest, gate and shard rows and the
/// pickers' choice.
@MainActor
@Observable
final class PolarWaveglassMirror {
    /// The shared status the panel scaffold reads (level, moves, status, message, watching, settings, summary).
    let status: PuzzleStatusMirror = PuzzleStatusMirror()
    /// The lens rows of the shown level, lens order.
    var lenses: [PolarWaveglassReadingRow] = []
    /// The crest rows of the shown snapshot.
    var crests: [PolarWaveglassReadingRow] = []
    /// The gate rows of the shown level.
    var gates: [PolarWaveglassReadingRow] = []
    /// The shard rows of the shown level.
    var shards: [PolarWaveglassReadingRow] = []
    /// The lens chosen for Step − and Step +, nil without one.
    var pickedLens: Int?
    /// The dial kind chosen for Step − and Step +, nil without one.
    var pickedKind: PolarDial?
    /// The words of the choice, for example "Lens 1 twist" ("Nothing chosen" without one).
    var pickedText: String = PolarWaveglassPresenter.nothingChosenText

    /// The chosen dial (the one the picker highlights): the chosen lens's chosen dial, nil unless both are chosen.
    var pickedDial: PolarVariable? {
        guard let pickedLens, let pickedKind else { return nil }
        return PolarVariable(lens: pickedLens, dial: pickedKind)
    }
}

/// The part of a drawn scene that decides its meshes: the shown level and the shown setting.
struct PolarWaveglassMeshKey: Hashable {
    /// The level id.
    let levelID: String
    /// The setting drawn (the pending step previewed).
    let setting: PolarSetting
}

/// The key of a drawn scene: the shown level and setting, the selection, the pending step, the highlight and the
/// tier.
struct PolarWaveglassSnapshotKey: Equatable {
    /// The level id.
    let levelID: String
    /// The setting drawn (the pending step previewed).
    let setting: PolarSetting
    /// The active interaction's selection, nil without one (it decides nothing compiled).
    let selection: PolarSelection?
    /// The pending step previewed, nil without one (it decided `setting`).
    let pending: PolarPendingStep?
    /// The dial, crest, gate or shard highlighted (a uniform only), nil without one.
    let highlight: PolarSelection?
    /// The quality tier, 0 … 3.
    let tier: Int

    /// The key without the selection, the pending step, the highlight and the tier: the part that decides the meshes
    /// of one tier.
    var meshKey: PolarWaveglassMeshKey {
        PolarWaveglassMeshKey(levelID: levelID, setting: setting)
    }
}

/// The presenter of Polar Waveglass (see the file header): the lit drawing with its unlit fallback, the input view,
/// the guide and the level list over a `PolarWaveglassExperienceCore`.
///
/// Cost: a frame draws the lit scene (one draw per part plus the backdrop) and compiles a snapshot only when the shown
/// level, setting or tier changed; a description is O(lenses + crests + gates + shards).
/// Deterministic apart from the event clock of the gesture timeouts and when an off-main hint search finishes.
@MainActor
public final class PolarWaveglassPresenter: ExperiencePresenter {
    /// The pure core this presenter draws.
    public typealias Core = PolarWaveglassExperienceCore

    /// Who draws the highlight: the interaction that last selected or previewed, or the panel's pickers.
    enum HighlightOwner: Equatable {
        /// The active interaction's selection.
        case interaction
        /// The pickers' chosen dial.
        case picker
    }

    /// The most cue presentations kept in ``cueLog``.
    nonisolated static let cueLogLimit: Int = 64
    /// The level count, 100.
    nonisolated static let levelCount: Int = PolarWaveglassExperienceCore.levelNumbers.upperBound
    /// The prefix of every panel identifier: "pw." (the guide's "pw.guide…" and the list's "pw.levels…" share it).
    nonisolated static let identifierPrefix: String = "pw."
    /// The identifier of the input view's holder.
    static let inputHostIdentifier: String = "pw.input.host"
    /// The summary's first words.
    nonisolated static let summaryPrefix: String = "Polar Waveglass."
    /// The play move controls (the tutorial's first step).
    nonisolated static let moveControls: Set<String> = ["polar.petals", "polar.amplitude", "polar.twist"]
    /// The tutorial's two levels (the Core's `PolarTutorial.tutorialLevels`, which is internal to its module).
    nonisolated static let tutorialLevels: (first: String, second: String) = ("pw-001", "pw-002")
    /// The prefixes of the play controls (a refusal of another control is "not possible").
    nonisolated static let playPrefixes: [String] = ["polar.", "play."]
    /// The words of the pickers without a chosen lens or dial.
    nonisolated static let nothingChosenText: String = "Nothing chosen"

    /// Whether Reduce Motion is on.
    let reduceMotion: Bool
    /// Whether Reduce Flashing is on.
    let reduceFlashing: Bool
    /// What the controls show.
    let mirror: PolarWaveglassMirror = PolarWaveglassMirror()
    /// The guide panel (tutorial, idea card, feedback, note; "pw.guide").
    let guideView: PolarWaveglassGuideView = PolarWaveglassGuideView()
    /// The level list ("pw.levels").
    let levelListView: PolarWaveglassLevelListView =
        PolarWaveglassLevelListView(list: PolarLevelList(progress: .fresh), progress: .fresh)
    /// The holder of the panel's input view ("pw.input.host"), swapped per level; the old view's gesture is cancelled.
    let inputHost: SingleViewHost = SingleViewHost(identifier: PolarWaveglassPresenter.inputHostIdentifier)
    /// The effect scene around the lit drawing with what it was drawn with (shared, L8; frame steps B1).
    let slot: LitEffectSlot<EffectScene, PolarWaveglassLitDrawing, PolarWaveglassSnapshotKey> =
        LitEffectSlot(requiresLitFrame: true, lit: { (scene: EffectScene) -> PolarWaveglassLitDrawing? in
            PolarWaveglassLitDrawing.litDrawing(of: scene)
        })
    /// The system flags read for the clues (tests replace it).
    var systemFlags: @MainActor () -> GuideSystemFlags = {
        GuideSystemFlags(differentiateWithoutColor: UIAccessibility.shouldDifferentiateWithoutColor)
    }
    /// The event clock of the gesture timeouts, the `UITouch.timestamp` clock (tests replace it).
    var eventClock: @MainActor () -> Double = { ProcessInfo.processInfo.systemUptime }

    /// The canvas interaction of the shown level (a value, mutated in place); nil before the first core.
    private(set) var canvas: PolarWaveglassInteraction?
    /// The level id the interactions belong to.
    private(set) var interactionLevelID: String?
    /// The source that last selected or previewed a step.
    private(set) var activeSource: PuzzleInputSource = .canvas
    /// Who draws the highlight.
    private(set) var highlightOwner: HighlightOwner = .interaction
    /// The latest core seen.
    private(set) var latestCore: PolarWaveglassExperienceCore?
    /// The last canvas size in points (the aspect a new canvas interaction is framed for); nil before a touch.
    private var canvasSize: Vec2?
    /// The kept snapshot per tier, keyed by level and setting (shared, L4).
    private var scenes: TierSnapshotCache<PolarWaveglassMeshKey, PolarSceneSnapshot> = TierSnapshotCache()
    /// The scene cache of the level last compiled (shared, Q2); empty before the first compile and after `shedCaches`.
    private let cacheSlot: LevelSceneCacheSlot<PolarSceneCache> = LevelSceneCacheSlot()
    /// The snapshot shown now (picking and the input view).
    private(set) var currentSnapshot: PolarSceneSnapshot?
    /// The level of ``currentSnapshot``.
    private(set) var currentLevel: PolarWaveglassLevel?
    /// The setting of ``currentSnapshot`` (the pending step previewed).
    private(set) var currentSetting: PolarSetting?
    /// The key of ``currentSnapshot`` with the shown selection, pending step and highlight.
    private(set) var currentKey: PolarWaveglassSnapshotKey?
    /// The level the effect scene's lit drawing was made for.
    private var drawnLevelID: String?
    /// The programs compiled in `setup`, released in `teardown` (shared, L7).
    private var warm: WarmProgramSet = WarmProgramSet()
    /// The port of the controls (set by `makeControls`, `send` and `pointer`).
    private weak var port: ExperienceActionPort?
    /// The tutorial step and the dismissed idea cards (shared, Q1).
    private var tutorial: GuideTutorialState<PolarTutorial> = GuideTutorialState(
        moveControls: PolarWaveglassPresenter.moveControls, first: PolarWaveglassPresenter.tutorialLevels.first,
        second: PolarWaveglassPresenter.tutorialLevels.second)
    /// The tutorial step shown (0 turn, 1 check, 2 back, 3 free, 4 done).
    var tutorialStep: Int { tutorial.step }
    /// The message line and the way the controls send actions (shared `PuzzleMessenger`): mirrors a message in the
    /// panel status, refreshes the guide from the latest core and announces through the guide view.
    private lazy var messenger: PuzzleMessenger = PuzzleMessenger(
        mirror: { [weak self] (text: String?) in self?.mirror.status.message = text },
        refresh: { [weak self] in
            guard let self, let core = self.latestCore else { return }
            self.showGuide(core)
        },
        announce: { [weak self] (text: String) in self?.guideView.announce(text) })
    /// The hint sentence shown and its search off the main actor (shared `PuzzleHintSearch`).
    private let hint: PuzzleHintSearch<PuzzleHintKey> = PuzzleHintSearch()
    /// The last refusal or announcement, shown until the next accepted action.
    var message: String? { messenger.message }
    /// The hint sentence shown, nil without one.
    var hintText: String? { hint.text }
    /// The solve celebration's clock (the shared `GuideCelebrationClock`).
    private var celebration: GuideCelebrationClock = GuideCelebrationClock()
    /// The celebration factor of the last frame (tests).
    private(set) var lastCelebration: Double = 1
    /// The presentations of the refusal cues, oldest first, at most ``cueLogLimit`` (shared `CueLog`, P8).
    private var cues: CueLog<GuideCuePresentation> = CueLog(limit: PolarWaveglassPresenter.cueLogLimit)
    /// The presentations of the refusal cues, oldest first (tests and diagnostics).
    var cueLog: [GuideCuePresentation] { cues.entries }

    /// A presenter with the given accessibility settings.
    ///
    /// Cost: O(1). Deterministic.
    init(reduceMotion: Bool, reduceFlashing: Bool) {
        self.reduceMotion = reduceMotion
        self.reduceFlashing = reduceFlashing
        PuzzleGuideWiring.wire(self, guide: guideView, levels: levelListView,
                               acknowledge: { (owner: PolarWaveglassPresenter) in owner.acknowledge() },
                               hint: { (owner: PolarWaveglassPresenter) in owner.requestHint() },
                               open: { (owner: PolarWaveglassPresenter, id: String) in owner.openLevel(id) },
                               refused: { (owner: PolarWaveglassPresenter, text: String) in owner.say(text) })
    }

    // MARK: Values read from the core

    /// The tier drawn: the core's, clamped to the look table (`QualityTierReading.drawTier`, P6; 4 looks).
    ///
    /// Cost: O(1).
    static func drawTier(_ core: PolarWaveglassExperienceCore) -> Int {
        core.drawTier(lookCount: WaveglassLookTable.standard.looks.count)
    }

    /// The core's state for tests: `level` → the open level id, `solved` → "true" while the open play is solved.
    ///
    /// Cost: O(1).
    static func probeValues(_ core: PolarWaveglassExperienceCore) -> [String: String] {
        core.probeValues
    }

    /// The shown play: the watched copy while watching, else the open play.
    ///
    /// Cost: O(1).
    static func shownPlay(_ core: PolarWaveglassExperienceCore) -> PolarWaveglassPlay {
        core.watchState?.play ?? core.play
    }

    /// The control and values of a play action of an interaction (the engine supplies the tick): a step of
    /// `lens<i>.<dial>` in direction k is `polar.<dial> [i, k]` (through `PolarVariable(controlID:)`); undo, redo,
    /// restart and commit are `play.undo`, `play.redo`, `play.restart` and `play.commit`. A step whose control id
    /// names no dial (never made by an interaction) is passed on as that id with the direction, which the engine
    /// refuses as an undeclared control.
    ///
    /// Cost: O(|control|).
    nonisolated static func control(for action: PolarWaveglassAction) -> (control: String, values: [Double]) {
        switch action {
        case .step(let control, let direction, _):
            guard let variable = PolarVariable(controlID: control) else { return (control, [Double(direction)]) }
            return ("polar." + variable.dial.rawValue, [Double(variable.lens), Double(direction)])
        case .undo: return ("play.undo", [])
        case .redo: return ("play.redo", [])
        case .restart: return ("play.restart", [])
        case .commit: return ("play.commit", [])
        }
    }

    /// The panel identifier of element `name`: "pw." and the name.
    ///
    /// Cost: O(name).
    nonisolated static func identifier(_ name: String) -> String {
        identifierPrefix + name
    }

    /// The seventeen lit programs in draw order (`PolarWaveglassShaders.programOrder`), named by their fragment, for
    /// the shared `WarmProgramSet`.
    ///
    /// Cost: O(programs) closures; no compile.
    static func programSources() -> [(name: String, source: () throws -> LitProgramSource)] {
        PolarWaveglassShaders.programOrder.map { (classIndex: Int) in
            (name: PolarWaveglassShaders.fragmentName(program: classIndex),
             source: { PolarWaveglassShaders.programSource(classIndex: classIndex) })
        }
    }

    /// The palette and variety of level `levelID`: `WaveglassPalette(name:)` of its curriculum entry's palette name
    /// and `WaveglassVariety(entry:)` (the level and the core carry neither); moonglass and the neutral variety when
    /// the bundled catalog cannot be read or has no such entry.
    ///
    /// Cost: O(levels) after the catalog's first load (cached per process). Deterministic.
    nonisolated static func look(levelID: String) -> (palette: WaveglassPalette, variety: WaveglassVariety) {
        guard let catalog = try? PolarWaveglassGame.loadCatalog() else { return (.moonglass, .neutral) }
        for entry in catalog.entries where entry.level.id == levelID {
            return (WaveglassPalette(name: entry.palette), WaveglassVariety(entry: entry))
        }
        return (.moonglass, .neutral)
    }

    // MARK: Scene

    /// The snapshot of `level` at `setting` and `tier`: the kept one of that tier when its key matches, else a cache
    /// snapshot from the level's scene cache (made again for another level, Q2).
    private func compiled(_ level: PolarWaveglassLevel, setting: PolarSetting,
                          tier: Int) throws -> PolarSceneSnapshot {
        let key: PolarWaveglassMeshKey = PolarWaveglassMeshKey(levelID: level.id, setting: setting)
        return try scenes.value(key: key, tier: tier) {
            try cacheSlot.borrow(levelID: level.id, make: { PolarSceneCache(level: level) }) {
                (cache: inout PolarSceneCache) -> PolarSceneSnapshot in
                try cache.snapshot(setting: setting, tier: tier)
            }
        }
    }

    /// Scene compilations since creation (tests: a frame without a change compiles nothing).
    var compileCount: Int { scenes.compileCount }

    /// The panel's input view shown, nil before the first level.
    private var inputView: PolarWaveglassInputView? { inputHost.shown as? PolarWaveglassInputView }

    /// The interaction that last selected or previewed a step: the panel's input view's or the canvas'.
    private var activeInteraction: PolarWaveglassInteraction? {
        if activeSource == .panel, let interaction = inputView?.interaction { return interaction }
        return canvas
    }

    /// The highlight shown: the pickers' chosen dial or the active interaction's selection; none while watching.
    private func shownHighlight(watching: Bool) -> PolarSelection? {
        guard !watching else { return nil }
        switch highlightOwner {
        case .picker:
            return mirror.pickedDial.map { (dial: PolarVariable) -> PolarSelection in .dial(dial) }
        case .interaction:
            return activeInteraction?.selection
        }
    }

    /// The aspect a new canvas interaction is framed for: the last canvas size's, else 1.
    private var canvasAspect: Double {
        guard let size = canvasSize, size.x > 0, size.y > 0, size.x.isFinite, size.y.isFinite else { return 1 }
        return size.x / size.y
    }

    /// Brings the interactions, the shown snapshot and the input view in line with `core`: new interactions (and an
    /// empty choice) when the shown level changed, then the snapshot at the shown setting (compiled only when its
    /// mesh key changed).
    @discardableResult
    private func refreshScene(_ core: PolarWaveglassExperienceCore) throws -> PolarSceneSnapshot {
        let shown = core.shown
        let play: PolarWaveglassPlay = Self.shownPlay(core)
        let tier: Int = Self.drawTier(core)
        if interactionLevelID != shown.level.id || canvas == nil {
            let base: PolarSceneSnapshot = try compiled(shown.level, setting: shown.state.setting, tier: tier)
            canvas = PolarWaveglassInteraction(level: shown.level, snapshot: base, aspect: canvasAspect)
            // Set before the swap, so nothing the old view still delivers makes the interactions again.
            interactionLevelID = shown.level.id
            inputHost.installInput(PolarWaveglassInputView()) { [weak self] (output: PolarInteractionOutput) in
                self?.deliver(output, from: .panel)
            }
            activeSource = .canvas
            highlightOwner = .interaction
            mirror.pickedLens = nil
            mirror.pickedKind = nil
            slot.drawnOrbit = nil
        }
        let interaction: PolarWaveglassInteraction? = shown.watching ? nil : activeInteraction
        let pending: PolarPendingStep? = interaction?.pending
        let setting: PolarSetting = interaction?.previewSetting(play) ?? shown.state.setting
        let snapshot: PolarSceneSnapshot = try compiled(shown.level, setting: setting, tier: tier)
        currentSnapshot = snapshot
        currentLevel = shown.level
        currentSetting = setting
        currentKey = PolarWaveglassSnapshotKey(levelID: shown.level.id, setting: setting,
                                               selection: interaction?.selection, pending: pending,
                                               highlight: shownHighlight(watching: shown.watching), tier: tier)
        inputView?.update(level: shown.level, snapshot: snapshot, play: play, tick: play.tick)
        return snapshot
    }

    /// The comfort settings of `settings` under this presenter's switches and the system flags.
    private func comfort(_ settings: GuideSettings) -> GuideComfort {
        GuideComfort(settings: settings, reduceMotion: reduceMotion, reduceFlashing: reduceFlashing,
                     system: systemFlags())
    }

    // MARK: ExperiencePresenter: GPU

    /// Compiles the seventeen lit programs through the registry's cache and sets the effect scene up again, or makes
    /// it when a snapshot is already known. A program that fails is recorded in ``warmFailure``; the lit drawing then
    /// takes its unlit fallback on the first frame.
    ///
    /// Cost: seventeen program compiles on a cold registry (cache hits otherwise) plus the effect scene's setup.
    public func setup(_ context: RenderContext) throws {
        warm.warm(Self.programSources(), registry: context.resources)
        if try !slot.setUpAgain(context), let level = currentLevel, let setting = currentSetting,
           let core = latestCore {
            _ = try makeEffect(level: level, setting: setting, tier: Self.drawTier(core), context: context)
        }
    }

    /// Why warming a program failed (the first failure, by fragment name), if it did.
    var warmFailure: String? { warm.failure }

    /// Follows the new drawable size.
    ///
    /// Cost: O(1) plus the effect scene's resize.
    public func resize(_ context: RenderContext) {
        slot.resize(context)
    }

    /// The effect scene around a new lit drawing of `level` at `setting`, `tier`'s look and the level's palette and
    /// variety, set up on `context`.
    private func makeEffect(level: PolarWaveglassLevel, setting: PolarSetting, tier: Int,
                            context: RenderContext) throws -> EffectScene {
        let look: WaveglassLook = WaveglassLookTable.standard.looks[tier]
        let chosen: (palette: WaveglassPalette, variety: WaveglassVariety) = Self.look(levelID: level.id)
        let made: EffectScene = try slot.install(key: currentKey, tier: tier, context: context) {
            try PolarWaveglassLitDrawing.effectScene(level: level, setting: setting, look: look,
                                                     palette: chosen.palette, variety: chosen.variety,
                                                     reduceFlashing: reduceFlashing)
        }
        drawnLevelID = level.id
        return made
    }

    /// The effect scene around the lit drawing, nil before setup and after teardown.
    var effect: EffectScene? { slot.effect }

    /// The lit drawing inside the effect scene, nil without one (tests force the fallback through its seams).
    var drawing: PolarWaveglassLitDrawing? { slot.drawing }

    /// Whether a frame of the lit drawing (not its fallback) has been drawn since the effect scene was made.
    var litFrameDrawn: Bool { slot.litFrameDrawn }

    /// Draws the shown play of `core` at the core's tier through the B1 steps of `LitEffectSlot` (see the file
    /// header).
    ///
    /// Cost: one lit frame; a snapshot compile only when the shown level, setting or tier changed.
    public func draw(_ core: PolarWaveglassExperienceCore, tier: Int, context: RenderContext,
                     frame: FrameInfo) throws {
        follow(core)
        try refreshScene(core)
        let drawTier: Int = Self.drawTier(core)
        let shown = core.shown
        let setting: PolarSetting = currentSetting ?? shown.state.setting
        // The lit drawing is bound to one level (and its palette and variety): another level gets a new effect scene.
        slot.dropIfLevelChanged(shown.level.id, drawn: &drawnLevelID, context: context)
        let scene: EffectScene = try slot.effect ?? makeEffect(level: shown.level, setting: setting, tier: drawTier,
                                                               context: context)
        guard let lit = slot.drawing else { return }
        slot.syncMesh(currentKey, meshChanged: { $0?.meshKey != $1?.meshKey },
                      update: { (drawing: PolarWaveglassLitDrawing) in drawing.update(setting: setting) })
        slot.syncTier(drawTier) { (effect: EffectScene) in
            PolarWaveglassLitDrawing.applyVaried(WaveglassLookTable.standard.looks[drawTier],
                                                 reduceFlashing: reduceFlashing, to: effect)
        }
        slot.syncOrbit(canvas?.orbit) { (drawing: PolarWaveglassLitDrawing) in
            if let canvas { drawing.camera = canvas.camera }
        }
        let guide: GuideComfort = comfort(core.settings)
        lit.setReduceMotion(guide.reduceMotion)
        lit.setHighlight(shownHighlight(watching: shown.watching), gain: PolarInputSettings.standard.highlightGain)
        lit.setClues(guide.clues)
        lit.setBeat(PolarComfortMapping.beat(frame.index, comfort: guide))
        lastCelebration = celebrationFactor(shown.state, time: frame.time)
        lit.setCelebration(factor: lastCelebration)
        advanceGestureClocks()
        try slot.renderNoting(scene, lit: lit, context: context, frame: frame) { showGuide(core) }
    }

    /// The celebration glow of `state` at frame time `time`: 1 unless solved; from the first frame that shows a solve,
    /// the shared `GuideCelebrationClock` (the reduced ramp under Reduce Motion or Reduce Flashing).
    private func celebrationFactor(_ state: PolarPlayState, time: Double) -> Double {
        celebration.factor(solved: Core.isSolved(state), fingerprint: state.fingerprint, time: time,
                           reduced: reduceMotion || reduceFlashing)
    }

    /// Advances both interactions' gesture timeouts to the event clock; a canvas output is delivered when it carries
    /// anything or changed the selection or the pending step (`PolarWaveglassInteraction.isQuiet(_:before:)`).
    private func advanceGestureClocks() {
        let now: Double = eventClock()
        guard now.isFinite else { return }
        inputView?.time(now: now)
        guard let before = canvas, let output = canvas?.time(now: now) else { return }
        if !PolarWaveglassInteraction.isQuiet(output, before: before) {
            deliver(output, from: .canvas)
        }
    }

    /// Tears the effect scene and the lit drawing down (every buffer, program and target, the unlit fallback's too),
    /// releases the warmed programs and drops the drawing.
    ///
    /// Cost: O(parts + programs).
    public func teardown(_ context: RenderContext) {
        slot.teardown(context)
        drawnLevelID = nil
        warm.release(context.resources)
    }

    /// Releases the drawing's GPU objects (rebuilt from its CPU state on the next frame), drops the kept snapshots of
    /// every tier but the shown one and the scene cache (made again at the next compile). Run on the memory warning.
    ///
    /// Cost: O(parts + kept tiers).
    public func shedCaches() {
        slot.shed()
        scenes.keepOnly(tier: currentKey?.tier)
        cacheSlot.drop()
    }

    /// The probes of a drawn frame: `PolarWaveglassFrameProbes.frameProbes` (the two left backdrop corners, `dark`);
    /// none before a frame of the lit drawing has been drawn or while it falls back to the unlit picture. They do not
    /// depend on pixels read back or on the core.
    ///
    /// Cost: O(1).
    public func probes(_ core: PolarWaveglassExperienceCore) -> [FrameProbe] {
        guard slot.probesAllowed else { return [] }
        return PolarWaveglassFrameProbes.frameProbes
    }

    // MARK: State in words

    /// Takes `core` in: the level list (Q7), the tutorial step (Q1) and the hint follow it.
    private func follow(_ core: PolarWaveglassExperienceCore) {
        latestCore = core
        tutorial.follow(core.progress)
        levelListView.follow(core.progress)
        hint.follow(current: core.hintKey)
    }

    /// The value of lens `lens` at `setting`: "petals <v>; amplitude <v>; twist <v>", each
    /// `PolarWaveglassInputMap.dialValue` (for example "petals 1, fixed; amplitude 2, fixed; twist 2, 30°,
    /// adjustable"). Cost: O(|allowed|). Deterministic.
    nonisolated static func lensValue(_ lens: Int, level: PolarWaveglassLevel, setting: PolarSetting) -> String {
        PolarDial.allCases.map { (dial: PolarDial) -> String in
            dial.rawValue + " " + PolarWaveglassInputMap.dialValue(PolarVariable(lens: lens, dial: dial),
                                                                   level: level, setting: setting)
        }.joined(separator: "; ")
    }

    /// The rows of the shown play: per lens its reading at `setting` (label "Lens <i + 1>", ``lensValue``); per
    /// crest, gate and shard of `snapshot` its `PolarWaveglassInputMap.controls` element (ids 20 + c, 200 + g and
    /// 300 + s, each with its label and its value). `snapshot` nil, or one of another setting, gives no crest, gate
    /// or shard rows.
    ///
    /// Cost: O(lenses + crests · gates + gates + shards). Deterministic.
    nonisolated static func rows(level: PolarWaveglassLevel, play: PolarWaveglassPlay, setting: PolarSetting,
                                 snapshot: PolarSceneSnapshot?) -> PolarWaveglassRows {
        var rows: PolarWaveglassRows = PolarWaveglassRows()
        for (index, lens) in level.lenses.enumerated() {
            rows.lenses.append(PolarWaveglassReadingRow(id: index, label: "Lens \(index + 1)",
                                                        value: lensValue(index, level: level, setting: setting),
                                                        adjustable: lens.isAdjustable))
        }
        guard let snapshot, snapshot.setting == setting else { return rows }
        let crestBase: Int = PolarWaveglassPicking.crestBase
        let gateBase: Int = PolarWaveglassPicking.gateBase
        let shardBase: Int = PolarWaveglassPicking.shardBase
        for control in PolarWaveglassInputMap.controls(level: level, play: play, snapshot: snapshot) {
            let id: Int = control.id
            let kind: WritableKeyPath<PolarWaveglassRows, [PolarWaveglassReadingRow]>
            let base: Int
            if id >= shardBase {
                (kind, base) = (\.shards, shardBase)
            } else if id >= gateBase {
                (kind, base) = (\.gates, gateBase)
            } else if id >= crestBase, id < PolarWaveglassPicking.lensBase {
                (kind, base) = (\.crests, crestBase)
            } else {
                continue
            }
            rows[keyPath: kind].append(PolarWaveglassReadingRow(id: id - base, label: control.label,
                                                                value: control.value, adjustable: false))
        }
        return rows
    }

    /// The summary readings of `play` at `setting`: every lens dial ("Lens <i + 1> <dial>" and its value), then every
    /// crest, gate and shard of `snapshot` (``rows``), in that order.
    ///
    /// Cost: as ``rows(level:play:setting:snapshot:)``. Deterministic.
    nonisolated static func readings(level: PolarWaveglassLevel, play: PolarWaveglassPlay, setting: PolarSetting,
                                     snapshot: PolarSceneSnapshot?) -> [(label: String, value: String)] {
        var list: [(label: String, value: String)] = []
        for lens in level.lenses.indices {
            for dial in PolarDial.allCases {
                let variable: PolarVariable = PolarVariable(lens: lens, dial: dial)
                list.append((label: PolarWaveglassInputMap.dialLabel(variable),
                             value: PolarWaveglassInputMap.dialValue(variable, level: level, setting: setting)))
            }
        }
        let rows: PolarWaveglassRows = Self.rows(level: level, play: play, setting: setting, snapshot: snapshot)
        for row in rows.crests + rows.gates + rows.shards {
            list.append((label: row.label, value: row.value))
        }
        return list
    }

    /// The status sentence of the shown play (`PolarGuideFeedback.sentence`: the watched copy while watching, else the
    /// open play), nil while playing with moves left.
    private static func sentence(_ core: PolarWaveglassExperienceCore) -> String? {
        PolarGuideFeedback.sentence(for: shownPlay(core))
    }

    /// The state in words (`PuzzleSummaryText`, prefix "Polar Waveglass."): the level, watching, every lens dial's,
    /// crest's, gate's and shard's reading, the moves, the outcome and the status sentence, then the tutorial
    /// instruction, the hint and the last message. Also refreshes the panel and the guide.
    ///
    /// Cost: O(lenses + crests · gates + gates + shards).
    public func describe(_ core: PolarWaveglassExperienceCore) -> String {
        follow(core)
        _ = try? refreshScene(core)
        let shown = core.shown
        let play: PolarWaveglassPlay = Self.shownPlay(core)
        let sentence: String? = Self.sentence(core)
        mirror.status.fill(core: core, levelCount: Self.levelCount, budget: shown.level.budget, sentence: sentence,
                           message: message)
        refreshRows(core)
        let instruction: String? = tutorial.instruction(levelID: core.levelID, enabled: core.settings.tutorial)
        let watch: (level: String, step: String)? = core.watchState.flatMap { watching in
            core.watchText.map { (text: String) in (level: watching.level, step: text) }
        }
        let readings: [(label: String, value: String)] = Self.readings(
            level: shown.level, play: play, setting: shown.state.setting, snapshot: currentSnapshot)
        let text: String = PuzzleSummaryText.compose(
            prefix: Self.summaryPrefix, levelNumber: core.levelNumber, levelCount: Self.levelCount,
            levelID: core.levelID, watch: watch, readings: readings,
            moves: shown.state.moves, budget: shown.level.budget,
            outcome: PuzzleCoreParts.outcomeText(core.outcome), sentence: sentence, tutorial: instruction,
            hint: hintText, message: message)
        mirror.status.summary = text
        showGuide(core)
        return text
    }

    /// Shows the guide (`PuzzleGuideText.show`, P7): the feedback (the last message, the hint, the watching text or
    /// the status sentence), over the idea card and the tutorial instruction, and the clue-fallback note.
    private func showGuide(_ core: PolarWaveglassExperienceCore) {
        let enabled: Bool = core.settings.tutorial
        let instruction: String? = tutorial.instruction(levelID: core.levelID, enabled: enabled)
        let card: String? = tutorial.card(levelID: core.levelID, progress: core.progress, enabled: enabled)
        let note: String? = PolarComfortMapping.notice(comfort: comfort(core.settings),
                                                       fallbackActive: drawing?.fallbackReason != nil)
        PuzzleGuideText.show(on: guideView, tutorial: instruction, card: card, status: Self.sentence(core),
                             message: message, hint: hintText, watch: core.watchText, hintLevel: core.hintLevel,
                             note: note)
    }

    // MARK: Controls

    /// The panel: the shared scaffold (status lines and buttons, sent through ``send(_:_:port:explainPlayRefusal:)``)
    /// with the lens readings, the lens and dial pickers, Step − and Step +, the crest, gate and shard readings, the
    /// guide, the input view and the level list, each UIKit view wrapped with the shared `HostedUIView`.
    ///
    /// Cost: O(1) to make; the view's body is O(lenses + crests + gates + shards).
    public func makeControls(_ port: ExperienceActionPort) -> AnyView {
        self.port = port
        return AnyView(PolarWaveglassControls(
            mirror: mirror, guideView: guideView, inputHost: inputHost, levelListView: levelListView,
            sendAction: { [weak self] (control: String, values: [Double]) in self?.send(control, values, port: port) },
            pickLens: { [weak self] (lens: Int) in self?.pickLens(lens) },
            pickDial: { [weak self] (dial: PolarDial) in self?.pickDial(dial) },
            stepAction: { [weak self] (direction: Int) in self?.stepPicked(direction: direction) },
            hintAction: { [weak self] in self?.requestHint() }))
    }

    /// Canvas gestures turn the petals, amplitude and twist dials.
    ///
    /// Cost: O(1).
    public var gestureActions: Set<String> { Self.moveControls }

    /// The native controls send every declared control.
    ///
    /// Cost: O(controls).
    public var nativeActions: Set<String> { Set(Core.actionIDs) }

    /// Routes a canvas touch through the canvas interaction with the shown snapshot and the view size in points.
    /// Nothing happens before the first core.
    ///
    /// Cost: O(1) plus a pick on a touch-down.
    public func pointer(_ event: PointerEvent, viewSize: Vec2, port: ExperienceActionPort) {
        self.port = port
        canvasSize = viewSize
        guard let core = latestCore, let snapshot = currentSnapshot else { return }
        let play: PolarWaveglassPlay = Self.shownPlay(core)
        guard let output = canvas?.handle(event, viewport: viewSize, snapshot: snapshot, play: play,
                                          tick: play.tick ?? 0) else { return }
        deliver(output, from: .canvas)
    }

    /// Forgets every touch in progress: nothing is sent and no pending step stays.
    ///
    /// Cost: O(1) plus one snapshot refresh.
    public func cancelPointers() {
        _ = canvas?.cancel()
        inputView?.cancelGesture()
        if let core = latestCore { _ = try? refreshScene(core) }
    }

    /// Chooses lens `lens` for Step − and Step + (a picker button); with a dial kind chosen, that dial of the lens
    /// then owns the highlight and its reading is announced (`PolarWaveglassInputMap.dialReading`), else the lens's
    /// reading is. A lens outside the shown play, or watching, changes nothing. A lens whose dial cannot turn may be
    /// chosen: a refused step is answered with the game's words.
    ///
    /// Cost: O(|allowed|) plus one reading.
    func pickLens(_ lens: Int) {
        guard let core = latestCore, core.watchState == nil else { return }
        let level: PolarWaveglassLevel = core.play.level
        guard lens >= 0, lens < level.lenses.count else { return }
        mirror.pickedLens = lens
        highlightOwner = .picker
        refreshPicked()
        announcePicked(level: level, setting: core.playState.setting)
    }

    /// Chooses dial kind `dial` (petals, amplitude or twist) for Step − and Step + (a picker button); with a lens
    /// chosen, that dial of the lens then owns the highlight and its reading is announced. Watching changes nothing.
    ///
    /// Cost: O(|allowed|) plus one reading.
    func pickDial(_ dial: PolarDial) {
        guard let core = latestCore, core.watchState == nil else { return }
        mirror.pickedKind = dial
        highlightOwner = .picker
        refreshPicked()
        announcePicked(level: core.play.level, setting: core.playState.setting)
    }

    /// Announces the choice: the chosen dial's reading when a lens and a dial are chosen, the lens's reading
    /// ("Lens <i + 1>: …") when only a lens is, the choice's words otherwise.
    private func announcePicked(level: PolarWaveglassLevel, setting: PolarSetting) {
        if let variable = mirror.pickedDial {
            let text: String = PolarWaveglassInputMap.dialReading(variable, level: level, setting: setting)
            say(text.isEmpty ? mirror.pickedText : text)
        } else if let lens = mirror.pickedLens {
            say("Lens \(lens + 1): " + Self.lensValue(lens, level: level, setting: setting))
        } else {
            say(mirror.pickedText)
        }
    }

    /// Step − or + (`polar.<dial> [i, direction]` of the chosen lens i and dial), `direction` −1 or +1; without a
    /// chosen lens and dial, "Select a dial first" (`PolarWaveglassInputMap.selectDialFirst`). The stepped dial is the
    /// highlighted one.
    ///
    /// Cost: O(1) plus the action.
    func stepPicked(direction: Int) {
        guard let port else { return }
        guard let variable = mirror.pickedDial else {
            say(PolarWaveglassInputMap.selectDialFirst)
            return
        }
        highlightOwner = .picker
        send("polar." + variable.dial.rawValue, [Double(variable.lens), Double(direction)], port: port)
    }

    /// Opens level `id` of the level list (`level.open [n]`); nothing without a port or for an id outside the catalog.
    ///
    /// Cost: O(1) plus the action.
    func openLevel(_ id: String) {
        guard let port, let number = Core.levelNumber(of: id) else { return }
        send("level.open", [Double(number)], port: port)
    }

    /// Handles one interaction output from `source`: the source becomes the active one (and owns the highlight) when
    /// it selects or previews a step, a selected dial becomes the pickers' chosen lens and dial, every action is sent
    /// (`PuzzleMessenger.sendMoves`, Q4), every piece of feedback is shown.
    ///
    /// Cost: O(actions + feedback) plus one snapshot refresh and the rows.
    func deliver(_ output: PolarInteractionOutput, from source: PuzzleInputSource) {
        if output.selection != nil || output.pending != nil {
            activeSource = source
            highlightOwner = .interaction
        }
        if let core = latestCore, core.watchState == nil, case .dial(let variable)? = output.selection,
           variable.lens >= 0, variable.lens < core.play.level.lenses.count {
            mirror.pickedLens = variable.lens
            mirror.pickedKind = variable.dial
        }
        present(output.feedback)
        PuzzleMessenger.sendMoves(
            output.actions, port: self.port, control: { (move: PolarWaveglassAction) in Self.control(for: move) },
            send: { (control: String, values: [Double], held: ExperienceActionPort) -> ActionResult in
                self.send(control, values, port: held, explainPlayRefusal: false)
            },
            refused: { (result: ActionResult, move: PolarWaveglassAction) in
                if let feedback = self.rejection(result, move: move, source: source) { self.present(feedback) }
            })
        if let core = latestCore {
            _ = try? refreshScene(core)
            refreshRows(core)
            showGuide(core)
        }
    }

    /// Refreshes the panel rows and the choice (a selection or a pending step changes a reading without an accepted
    /// action, so the shell does not describe the core then). The crest, gate and shard rows are taken only from a
    /// snapshot of the shown play's own setting (a preview snapshot keeps the previous ones).
    private func refreshRows(_ core: PolarWaveglassExperienceCore) {
        let shown = core.shown
        let rows: PolarWaveglassRows = Self.rows(level: shown.level, play: Self.shownPlay(core),
                                                 setting: shown.state.setting, snapshot: currentSnapshot)
        if mirror.lenses != rows.lenses { mirror.lenses = rows.lenses }
        if currentSnapshot?.setting == shown.state.setting {
            if mirror.crests != rows.crests { mirror.crests = rows.crests }
            if mirror.gates != rows.gates { mirror.gates = rows.gates }
            if mirror.shards != rows.shards { mirror.shards = rows.shards }
        }
        refreshPicked()
    }

    /// The words of a choice: "Lens <i + 1> <dial>" (`PolarWaveglassInputMap.dialLabel`) with both chosen, "Lens
    /// <i + 1>" with only a lens, the dial's name capitalised ("Petals", "Amplitude", "Twist") with only a dial, or
    /// "Nothing chosen".
    ///
    /// Cost: O(1). Deterministic.
    nonisolated static func pickedText(lens: Int?, dial: PolarDial?) -> String {
        switch (lens, dial) {
        case (let lens?, let dial?):
            return PolarWaveglassInputMap.dialLabel(PolarVariable(lens: lens, dial: dial))
        case (let lens?, nil):
            return "Lens \(lens + 1)"
        case (nil, let dial?):
            return dial.rawValue.prefix(1).uppercased() + dial.rawValue.dropFirst()
        case (nil, nil):
            return nothingChosenText
        }
    }

    /// Refreshes the words of the choice (``pickedText(lens:dial:)``).
    private func refreshPicked() {
        let text: String = Self.pickedText(lens: mirror.pickedLens, dial: mirror.pickedKind)
        if mirror.pickedText != text { mirror.pickedText = text }
    }

    /// The interaction's feedback for a refused play action (`PuzzleCoreParts.refusedCopy`, Q5): the refused play is
    /// copied from the latest core and asked once more, which gives the typed refusal. Nil for a refusal that is not
    /// the play's.
    private func rejection(_ result: ActionResult, move: PolarWaveglassAction,
                           source: PuzzleInputSource) -> [PolarFeedback]? {
        let interaction: PolarWaveglassInteraction? = source == .panel ? inputView?.interaction : canvas
        return PuzzleCoreParts.refusedCopy(
            result, core: latestCore,
            apply: { (play: inout PolarWaveglassPlay) -> Result<PolarWaveglassPlay.Outcome, ActionRejected> in
                play.apply(move)
            },
            answer: { (refused: ActionRejected, core: PolarWaveglassExperienceCore) -> [PolarFeedback]? in
                interaction?.rejected(refused, action: move, play: core.play)
            })
    }

    /// Shows the announcements of `feedback` and logs the cue presentations.
    private func present(_ feedback: [PolarFeedback]) {
        let settings: GuideSettings = latestCore?.settings ?? .standard
        for item in feedback {
            switch item {
            case .cue(let cue):
                cues.append(PolarComfortMapping.cue(cue, comfort: comfort(settings)))
            case .announce(let text):
                say(text)
            }
        }
    }

    /// Shows and announces `text` as the message.
    private func say(_ text: String) {
        messenger.say(text)
    }

    /// Sends `control` with `values`; an accepted action clears the message and advances the tutorial, a refusal is
    /// shown in words (a play rule's refusal only when `explainPlayRefusal`: an interaction's action is explained by
    /// the interaction's own feedback instead).
    ///
    /// Cost: one engine action plus O(1) for a refusal's words.
    @discardableResult
    func send(_ control: String, _ values: [Double], port: ExperienceActionPort,
              explainPlayRefusal: Bool = true) -> ActionResult {
        self.port = port
        return messenger.send(control, values, port: port,
                              accepted: { (sent: String) in self.advanceTutorial(after: sent) },
                              refusal: { (result: ActionResult) -> String? in
                                  PuzzleCoreParts.presenterRefusal(
                                      result, control: control, values: values, core: self.latestCore,
                                      playPrefixes: Self.playPrefixes, explainPlayRefusal: explainPlayRefusal,
                                      notPossible: SceneAnnouncements.notPossible,
                                      playText: { (code: String, core: PolarWaveglassExperienceCore) -> String in
                                          Self.playRefusalText(code, control: control,
                                                               lens: PuzzleCoreParts.index(values.first),
                                                               play: core.play)
                                      })
                              })
    }

    /// The words of a play rule refusal code `r03-g09.<reason>` (`PolarWaveglassInputMap.refusalText` with the stepped
    /// dial: the ended-level text of the play for `levelEnded`, "Lens <i + 1>'s twist is fixed", "… petals are
    /// fixed", "… amplitude is fixed", the shared no-moves, undo and redo texts; the shared "not possible" text for a
    /// reason without words (`staleTick`), an unknown code or a fixed-dial refusal without its dial); `control` is the
    /// sent control (`polar.<dial>` names the dial) and `lens` its first value, if any.
    ///
    /// Cost: O(1). Deterministic.
    static func playRefusalText(_ code: String, control: String, lens: Int?, play: PolarWaveglassPlay) -> String {
        let head: String = PolarCodes.codePrefix + "."
        guard code.hasPrefix(head),
              let reason = ActionRejected.Reason(rawValue: String(code.dropFirst(head.count))) else {
            return SceneAnnouncements.notPossible
        }
        // The tick and the direction are not read by the text table; 0 and 1 stand in for them.
        let action: PolarWaveglassAction?
        let dialHead: String = "polar."
        if let lens, control.hasPrefix(dialHead),
           let dial = PolarDial(rawValue: String(control.dropFirst(dialHead.count))) {
            action = .step(control: PolarVariable(lens: lens, dial: dial).controlID, direction: 1, tick: 0)
        } else {
            action = nil
        }
        return PolarWaveglassInputMap.refusalText(reason, action: action, play: play)
            ?? SceneAnnouncements.notPossible
    }

    // MARK: Tutorial and hints

    /// The tutorial's events (`GuideTutorialState.advance`, Q1): an accepted turn completes step 0; a solve of pw-001
    /// step 1; a solve of pw-002 step 2.
    private func advanceTutorial(after control: String) {
        guard let core = latestCore else { return }
        tutorial.advance(after: control, solved: core.isSolved, levelID: core.levelID)
    }

    /// The guide's acknowledge button (`GuideTutorialState.acknowledge`, Q1): hides the idea card shown, else
    /// acknowledges the tutorial's last step; with nothing to acknowledge it says so.
    ///
    /// Cost: O(cards).
    func acknowledge() {
        guard let core = latestCore else { return }
        if tutorial.acknowledge(levelID: core.levelID, progress: core.progress,
                                enabled: core.settings.tutorial) == .nothing {
            say(PolarGuideFeedback.nothingToAcknowledge)
            return
        }
        showGuide(core)
    }

    /// The hint buttons (`PuzzleHintSearch.requestNext`, P7): sends `hint.next` (the core's ladder one level up,
    /// capped at 3), then searches the hint sentence of the new level for the shown play off the main actor.
    ///
    /// Cost: one engine action on the main actor; the search runs off it.
    func requestHint() {
        hint.requestNext(port: port, core: { self.latestCore },
                         send: { (port: ExperienceActionPort) -> ActionResult in
                             self.send("hint.next", [], port: port)
                         },
                         search: { (play: PolarWaveglassPlay, ladderLevel: Int) -> String in
                             PolarGuideFeedback.hintSentence(
                                 PolarGuideFeedback.hint(level: play.level, play: play, ladderLevel: ladderLevel))
                         },
                         shown: { [weak self] in
                             guard let self, let core = self.latestCore else { return }
                             self.showGuide(core)
                         })
    }
}

/// The control panel of Polar Waveglass: the shared `PuzzlePanelScaffold` (status lines, the shared buttons and the
/// hosted views, identifiers "pw.<name>") with one reading per lens, the lens picker, the dial picker, the choice,
/// Step − and Step +, one reading per crest, gate and shard; labelled buttons only (no segmented picker).
struct PolarWaveglassControls: View {
    /// What the panel shows.
    let mirror: PolarWaveglassMirror
    /// The guide view.
    let guideView: PolarWaveglassGuideView
    /// The holder of the input view.
    let inputHost: SingleViewHost
    /// The level list.
    let levelListView: PolarWaveglassLevelListView
    /// Sends a control with its values through the presenter.
    let sendAction: (String, [Double]) -> Void
    /// Chooses a lens through the presenter.
    let pickLens: (Int) -> Void
    /// Chooses a dial kind through the presenter.
    let pickDial: (PolarDial) -> Void
    /// Steps the chosen dial of the chosen lens by a direction (−1, +1) through the presenter.
    let stepAction: (Int) -> Void
    /// Asks the presenter for the next hint.
    let hintAction: () -> Void

    /// The panel. The hosted views carry their own identifiers ("pw.guide", "pw.input.host", "pw.levels").
    ///
    /// Cost: O(lenses + crests + gates + shards).
    var body: some View {
        PuzzlePanelScaffold(mirror: mirror.status, identifier: { PolarWaveglassPresenter.identifier($0) },
                            hasHint: true, tagsHostedViews: false, levelCount: PolarWaveglassPresenter.levelCount,
                            send: sendAction, hint: hintAction, guide: HostedUIView(guideView),
                            input: HostedUIView(inputHost), levels: HostedUIView(levelListView)) {
            ForEach(mirror.lenses) { (row: PolarWaveglassReadingRow) in
                reading(row.label, row.value, "lens.\(row.id)")
            }
            PuzzlePanelRow {
                ForEach(mirror.lenses) { (row: PolarWaveglassReadingRow) in
                    pickerButton(row.label, chosen: mirror.pickedLens == row.id, name: "choose-lens.\(row.id)") {
                        pickLens(row.id)
                    }
                }
            }
            PuzzlePanelRow {
                ForEach(PolarDial.allCases, id: \.self) { (dial: PolarDial) in
                    pickerButton(PolarWaveglassPresenter.pickedText(lens: nil, dial: dial),
                                 chosen: mirror.pickedKind == dial, name: "choose-dial.\(dial.rawValue)") {
                        pickDial(dial)
                    }
                }
            }
            Text(mirror.pickedText)
                .accessibilityIdentifier(PolarWaveglassPresenter.identifier("picked"))
            PuzzlePanelRow {
                button("Step back", "step-minus", title: "Step \u{2212}") { stepAction(-1) }
                button("Step forward", "step-plus", title: "Step +") { stepAction(1) }
            }
            ForEach(mirror.crests) { (row: PolarWaveglassReadingRow) in
                reading(row.label, row.value, "crest.\(row.id)")
            }
            ForEach(mirror.gates) { (row: PolarWaveglassReadingRow) in
                reading(row.label, row.value, "gate.\(row.id)")
            }
            ForEach(mirror.shards) { (row: PolarWaveglassReadingRow) in
                reading(row.label, row.value, "shard.\(row.id)")
            }
        }
    }

    /// A picker button named `label`: identifier "pw.<name>", accessibility label "Choose <label>" ("<label>, chosen"
    /// once chosen), title "<label>" ("✓" appended once chosen).
    private func pickerButton(_ label: String, chosen: Bool, name: String,
                              action: @escaping () -> Void) -> some View {
        let title: String = label + (chosen ? " \u{2713}" : "")
        return button(chosen ? "\(label), chosen" : "Choose \(label)", name, title: title, action: action)
    }

    /// A reading element: the visible "label: value" with the VoiceOver label and value, identifier "pw.<name>".
    private func reading(_ label: String, _ value: String, _ name: String) -> some View {
        Text("\(label): \(value)")
            .accessibilityLabel(label)
            .accessibilityValue(value)
            .accessibilityIdentifier(PolarWaveglassPresenter.identifier(name))
    }

    /// The shared `PuzzlePanelButton` with accessibility label `label`, identifier "pw.<name>" and visible `title`
    /// (the label when nil).
    private func button(_ label: String, _ name: String, title: String? = nil,
                        action: @escaping () -> Void) -> some View {
        PuzzlePanelButton(label, identifier: PolarWaveglassPresenter.identifier(name), title: title, action: action)
    }
}
#endif
