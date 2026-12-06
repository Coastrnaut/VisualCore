// BesselFountainPresenter — feature R03-G07-10 (T-R03G0710-010, FR-R03G0710-002, 004, research R7; plan "Context
// lifecycle"; contract specs/r03-g07-10-implementation-lock-and-device-read/contracts/api.md). The adapter of Bessel
// Fountain to the shared experience host, in the shape of Gradient Locksmith's presenter (R03-G06-10) and written on
// the shared presenter pieces only: R03-G04-10's `TierSnapshotCache`, `PuzzleCoreParts`, `PuzzleSummaryText`,
// `WarmProgramSet`, `LitEffectSlot`, `PuzzleStatusMirror`, `PuzzlePanelScaffold`, `PuzzleMessenger` and
// `PuzzleHintSearch`, R03-G05-10's P6 … P8 (`QualityTierReading.drawTier`, `PuzzleHintSearch.requestNext`,
// `PuzzleGuideText.show`, `CueLog`, `PuzzleStatusMirror.fill`), R03-G06-10's Q1 … Q8 (`GuideTutorialState`,
// `LevelSceneCacheSlot`, `SingleViewHost.installInput`, `PuzzleMessenger.sendMoves`, `PuzzleCoreParts.refusedCopy`,
// `PuzzleCoreParts.index` and `presenterRefusal`, `LevelListView.follow`, `PuzzleGuideWiring`) and this gate's lift B1
// (`LitEffectSlot.dropIfLevelChanged`, `syncMesh`, `syncTier`, `syncOrbit` and `renderNoting`). It adds no rule, look
// or shader: it routes the R03-G07-04 … 09 pieces.
//
// Drawing: the shown play is the open level's play, or the watched copy while watching. The presenter keeps a
// `FountainSceneSnapshot` of the shown level at the shown setting (the pending step of the active interaction
// previewed, `BesselFountainInteraction.previewSetting`) and tier `core.drawTier`, in a `TierSnapshotCache` whose key
// is the level and the setting: the scene compiler reads only the level, the setting and the tier, and the selection,
// the pending step and the highlight are uniforms or decide the setting, so a key that differs only in them compiles
// nothing (the slot's drawn key holds all of level, setting, selection, pending step, highlight and tier). One
// snapshot is kept per tier; the `FountainSceneCache` it is made from lives in a `LevelSceneCacheSlot` and is made
// again when the shown level changes. That snapshot feeds the picking of both interactions and the panel's input view.
// The frame is drawn by `BesselFountainLitDrawing` inside the shared `EffectScene`
// (`effectScene(level:setting:look:reduceFlashing:)`) held by a `LitEffectSlot` (`requiresLitFrame` true), through the
// five B1 steps: another level drops the effect scene (`dropIfLevelChanged`: the drawing is bound to one level), a
// changed setting is handed over with `update(setting:)` (`syncMesh`), a changed tier with
// `apply(_:reduceFlashing:to:)` (`syncTier`: look, uniforms and the glow graph), the camera is the canvas interaction's bounded orbit (`syncOrbit`),
// then the uniforms (Reduce Motion, the highlight with `FountainInputSettings.standard.highlightGain`, the clues of
// `GuideComfort`, the beat — the frame index, held at 0 under Reduce Motion by `FountainComfortMapping.beat` — and the
// solve celebration of the shared `GuideCelebrationClock`) and the render that notes the frame and refreshes the guide
// when the fallback state flips (`renderNoting`).
//
// Lifecycle: `setup` compiles the fourteen lit programs (`BesselFountainShaders.programOrder`: the backdrop, rim,
// emitter, pump, crowns, lids and sheet classes, the three highlight variants and the four clue variants) through the
// registry's program cache with a `WarmProgramSet`, so the first frame finds them cached, and sets the effect scene up
// again (or makes it, when a snapshot is already known: the shell describes the prepared core before the host exists).
// A lit program that fails is the lit drawing's own fail-closed fallback: it sets `fallbackReason` and hands drawing to
// `BesselFountainGeometryDrawing` (the unlit R03-G07-04 picture); no probe is declared then and the guide notes it
// while clues are on (`FountainComfortMapping.notice`). Tests force it through the drawing's seams (``drawing`` →
// `failAfterBuildsForTesting` or `failSetupForTesting`). `teardown` tears the effect scene down (every buffer, program
// and target, the fallback's too), releases the warmed programs and drops the drawing; the next `setup` or frame
// builds it again. `shedCaches` (the memory warning) releases the drawing's GPU objects (`releaseGPU`, rebuilt from its
// CPU state on the next frame), drops the kept snapshots of every other tier and the scene cache
// (`LevelSceneCacheSlot.drop()`). A scene compile error propagates from `draw` (the shell's failure view).
//
// Input: canvas touches go to the presenter's `BesselFountainInteraction` (a value, held as a `var`; picking with the
// kept snapshot and the view size); the panel holds `BesselFountainInputView` (hardware keys, VoiceOver and Switch
// Control dials, crowns, slabs and the pump) in a shared `SingleViewHost` ("bf.input.host", installed with
// `installInput`), with its own interaction of the same level. Every action either produces is sent through the
// `ExperienceActionPort` (the engine supplies the tick) by `PuzzleMessenger.sendMoves`; a rule refusal of a play
// action is turned into feedback by `BesselFountainInteraction.rejected(_:action:state:)` with the refusal of a copy
// of the refused play (`PuzzleCoreParts.refusedCopy`), other refusals into words (`PuzzleCoreParts.presenterRefusal`).
// The latest source to select or preview a step owns the highlight and the preview. Both interactions are made again
// when the shown level changes.
//
// Panel: the shared `PuzzlePanelScaffold` (identifiers "bf.…": level, moves (the budget), status, message, the shared
// Undo, Redo, Restart, Check ("bf.commit"), Hint, level, watching and settings buttons) with Bessel Fountain's rows:
// per slot its reading ("bf.slot.s", `BesselFountainInputMap.controls`), the slot picker (one button per slot,
// "bf.choose.s"; labelled buttons, no segmented picker), the chosen slot ("bf.picked"), Mode down ("bf.mode-down":
// `fountain.step [s, 0, −1]` of the chosen slot), Mode up ("bf.mode-up": `[s, 0, 1]`), Level down ("bf.level-down":
// `[s, 1, −1]`) and Level up ("bf.level-up": `[s, 1, 1]`), then per crown its reading ("bf.crown.c") and the pump's
// ("bf.pump"). Then the guide view ("bf.guide", feedback sentence first, the clue-fallback note), the input host and
// the level list ("bf.levels"). The picker's choice follows the interactions too: a dial an interaction selects makes
// its slot the chosen one, so the step buttons act on what was chosen last by any source. Hints are the core's ladder
// (`hint.next`); the hint sentence of the ladder's level is searched off the main actor.
//
// Words: the summary (`PuzzleSummaryText`, prefix "Bessel Fountain.") reads every slot (kind, mode and level), every
// crown (window, height, reached and the direction it asks for), every lid slab (ceiling, clear or touched) and the
// pump in use — the accessibility readings of `BesselFountainInputMap.controls` — then the moves, the outcome and
// `FountainGuideFeedback.sentence`.
//
// Probes (FR-R03G0710-004): `BesselFountainFrameProbes.frameProbes` of the Scene target (backdrop-top-left and
// backdrop-bottom-left, `dark`): the lit drawing clears black and its backdrop is dark at every tier. None before a
// frame of the lit drawing has been drawn or while it falls back (`LitEffectSlot.probesAllowed`). `probeValues(_:)`
// gives the core's state for tests as the pairs `level` → "bf-001", `solved` → "false".
//
// No purchase, store, network or clock-driven rule: only presentation reads the event clock (the gesture timeouts).
#if os(iOS)
import BesselFountainCore
import BesselFountainScene
import Foundation
import SwiftUI
import UIKit
import VisualCoreEffects
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreUI

/// One slot row of the panel: the slot's index and its reading.
struct BesselFountainSlotRow: Equatable, Identifiable {
    /// The slot index, 0 … slots − 1.
    let id: Int
    /// The spoken label, for example "Slot 2".
    let label: String
    /// The VoiceOver value, for example "mode and level; mode 3, 2 of 3; level +1 of ±2".
    let value: String
    /// Whether the slot is adjustable (a fixed slot answers a step button with its refusal).
    let adjustable: Bool
}

/// One reading row of the panel or the summary that is not a slot: a crown, a lid slab or the pump.
struct BesselFountainReadingRow: Equatable, Identifiable {
    /// The index within its kind (crown c, slab l; 0 for the pump).
    let id: Int
    /// The spoken label, for example "Crown at ring 3", "Lid over rings 4 to 6" or "Pump".
    let label: String
    /// The reading without its label, for example "needs 0.56 to 1.06, height 0.00, not reached, raise by 0.56".
    let value: String
}

/// The readings of one shown play, in `BesselFountainInputMap.controls` order: slots, crowns, slabs, the pump.
struct BesselFountainRows: Equatable {
    /// The slot rows, slot order.
    var slots: [BesselFountainSlotRow] = []
    /// The crown rows, level order.
    var crowns: [BesselFountainReadingRow] = []
    /// The lid slab rows, slab order.
    var slabs: [BesselFountainReadingRow] = []
    /// The pump row, nil without one.
    var pump: BesselFountainReadingRow?
}

/// What the controls show: the shared status lines plus Bessel Fountain's slot, crown and pump rows and the picker's
/// choice.
@MainActor
@Observable
final class BesselFountainMirror {
    /// The shared status the panel scaffold reads (level, moves, status, message, watching, settings, summary).
    let status: PuzzleStatusMirror = PuzzleStatusMirror()
    /// The slot rows of the shown level, slot order.
    var slots: [BesselFountainSlotRow] = []
    /// The crown rows of the shown level, level order.
    var crowns: [BesselFountainReadingRow] = []
    /// The pump row of the shown level, nil before the first core.
    var pump: BesselFountainReadingRow?
    /// The slot chosen for the step buttons, nil without one.
    var pickedSlot: Int?
    /// The dial of the chosen slot shown highlighted (the level dial unless the slot is fixed or the mode dial was
    /// stepped or selected last).
    var pickedDial: FountainDial = .level
    /// The words of the choice, for example "Slot 2" ("Nothing chosen" without one).
    var pickedText: String = BesselFountainPresenter.nothingChosenText
}

/// The part of a drawn scene that decides its meshes: the shown level and the shown setting.
struct BesselFountainMeshKey: Hashable {
    /// The level id.
    let levelID: String
    /// The setting drawn (the pending step previewed).
    let setting: FountainSetting
}

/// The key of a drawn scene: the shown level and setting, the selection, the pending step, the highlight and the
/// tier.
struct BesselFountainSnapshotKey: Equatable {
    /// The level id.
    let levelID: String
    /// The setting drawn (the pending step previewed).
    let setting: FountainSetting
    /// The active interaction's selection, nil without one (it decides nothing compiled).
    let selection: FountainSelection?
    /// The pending step previewed, nil without one (it decided `setting`).
    let pending: FountainPendingStep?
    /// The dial, crown or slab highlighted (a uniform only), nil without one.
    let highlight: FountainSelection?
    /// The quality tier, 0 … 3.
    let tier: Int

    /// The key without the selection, the pending step, the highlight and the tier: the part that decides the meshes
    /// of one tier.
    var meshKey: BesselFountainMeshKey {
        BesselFountainMeshKey(levelID: levelID, setting: setting)
    }
}

/// The presenter of Bessel Fountain (see the file header): the lit drawing with its unlit fallback, the input view,
/// the guide and the level list over a `BesselFountainExperienceCore`.
///
/// Cost: a frame draws the lit scene (one draw per part plus the backdrop) and compiles a snapshot only when the shown
/// level, setting or tier changed; a description is O(slots + crowns + lids³) plus one judgement per reading.
/// Deterministic apart from the event clock of the gesture timeouts and when an off-main hint search finishes.
@MainActor
public final class BesselFountainPresenter: ExperiencePresenter {
    /// The pure core this presenter draws.
    public typealias Core = BesselFountainExperienceCore

    /// Who draws the highlight: the interaction that last selected or previewed, or the panel's picker.
    enum HighlightOwner: Equatable {
        /// The active interaction's selection.
        case interaction
        /// The picker's chosen slot.
        case picker
    }

    /// The most cue presentations kept in ``cueLog``.
    nonisolated static let cueLogLimit: Int = 64
    /// The level count, 100.
    nonisolated static let levelCount: Int = BesselFountainExperienceCore.levelNumbers.upperBound
    /// The prefix of every panel identifier: "bf." (the guide's "bf.guide…" and the list's "bf.levels…" share it).
    nonisolated static let identifierPrefix: String = "bf."
    /// The identifier of the input view's holder.
    static let inputHostIdentifier: String = "bf.input.host"
    /// The summary's first words.
    nonisolated static let summaryPrefix: String = "Bessel Fountain."
    /// The play move controls (the tutorial's first step).
    nonisolated static let moveControls: Set<String> = ["fountain.step"]
    /// The tutorial's two levels.
    nonisolated static let tutorialLevels: (first: String, second: String) = ("bf-001", "bf-002")
    /// The prefixes of the play controls (a refusal of another control is "not possible").
    nonisolated static let playPrefixes: [String] = ["fountain.", "play."]
    /// The words of the picker without a chosen slot.
    nonisolated static let nothingChosenText: String = "Nothing chosen"

    /// Whether Reduce Motion is on.
    let reduceMotion: Bool
    /// Whether Reduce Flashing is on.
    let reduceFlashing: Bool
    /// What the controls show.
    let mirror: BesselFountainMirror = BesselFountainMirror()
    /// The guide panel (tutorial, idea card, feedback, note; "bf.guide").
    let guideView: BesselFountainGuideView = BesselFountainGuideView()
    /// The level list ("bf.levels").
    let levelListView: BesselFountainLevelListView =
        BesselFountainLevelListView(list: FountainLevelList(progress: .fresh), progress: .fresh)
    /// The holder of the panel's input view ("bf.input.host"), swapped per level; the old view's gesture is cancelled.
    let inputHost: SingleViewHost = SingleViewHost(identifier: BesselFountainPresenter.inputHostIdentifier)
    /// The effect scene around the lit drawing with what it was drawn with (shared, L8; frame steps B1).
    let slot: LitEffectSlot<EffectScene, BesselFountainLitDrawing, BesselFountainSnapshotKey> =
        LitEffectSlot(requiresLitFrame: true, lit: { (scene: EffectScene) -> BesselFountainLitDrawing? in
            BesselFountainLitDrawing.litDrawing(of: scene)
        })
    /// The system flags read for the clues (tests replace it).
    var systemFlags: @MainActor () -> GuideSystemFlags = {
        GuideSystemFlags(differentiateWithoutColor: UIAccessibility.shouldDifferentiateWithoutColor)
    }
    /// The event clock of the gesture timeouts, the `UITouch.timestamp` clock (tests replace it).
    var eventClock: @MainActor () -> Double = { ProcessInfo.processInfo.systemUptime }

    /// The canvas interaction of the shown level (a value, mutated in place); nil before the first core.
    private(set) var canvas: BesselFountainInteraction?
    /// The level id the interactions belong to.
    private(set) var interactionLevelID: String?
    /// The source that last selected or previewed a step.
    private(set) var activeSource: PuzzleInputSource = .canvas
    /// Who draws the highlight.
    private(set) var highlightOwner: HighlightOwner = .interaction
    /// The latest core seen.
    private(set) var latestCore: BesselFountainExperienceCore?
    /// The last canvas size in points (the aspect a new canvas interaction is framed for); nil before a touch.
    private var canvasSize: Vec2?
    /// The kept snapshot per tier, keyed by level and setting (shared, L4).
    private var scenes: TierSnapshotCache<BesselFountainMeshKey, FountainSceneSnapshot> = TierSnapshotCache()
    /// The scene cache of the level last compiled (shared, Q2); empty before the first compile and after `shedCaches`.
    private let cacheSlot: LevelSceneCacheSlot<FountainSceneCache> = LevelSceneCacheSlot()
    /// The snapshot shown now (picking and the input view).
    private(set) var currentSnapshot: FountainSceneSnapshot?
    /// The level of ``currentSnapshot``.
    private(set) var currentLevel: BesselFountainLevel?
    /// The setting of ``currentSnapshot`` (the pending step previewed).
    private(set) var currentSetting: FountainSetting?
    /// The key of ``currentSnapshot`` with the shown selection, pending step and highlight.
    private(set) var currentKey: BesselFountainSnapshotKey?
    /// The level the effect scene's lit drawing was made for.
    private var drawnLevelID: String?
    /// The programs compiled in `setup`, released in `teardown` (shared, L7).
    private var warm: WarmProgramSet = WarmProgramSet()
    /// The port of the controls (set by `makeControls`, `send` and `pointer`).
    private weak var port: ExperienceActionPort?
    /// The tutorial step and the dismissed idea cards (shared, Q1).
    private var tutorial: GuideTutorialState<FountainTutorial> = GuideTutorialState(
        moveControls: BesselFountainPresenter.moveControls, first: BesselFountainPresenter.tutorialLevels.first,
        second: BesselFountainPresenter.tutorialLevels.second)
    /// The tutorial step shown (0 step, 1 check, 2 lower, 3 free, 4 done).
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
    private var cues: CueLog<GuideCuePresentation> = CueLog(limit: BesselFountainPresenter.cueLogLimit)
    /// The presentations of the refusal cues, oldest first (tests and diagnostics).
    var cueLog: [GuideCuePresentation] { cues.entries }

    /// A presenter with the given accessibility settings.
    ///
    /// Cost: O(1). Deterministic.
    init(reduceMotion: Bool, reduceFlashing: Bool) {
        self.reduceMotion = reduceMotion
        self.reduceFlashing = reduceFlashing
        PuzzleGuideWiring.wire(self, guide: guideView, levels: levelListView,
                               acknowledge: { (owner: BesselFountainPresenter) in owner.acknowledge() },
                               hint: { (owner: BesselFountainPresenter) in owner.requestHint() },
                               open: { (owner: BesselFountainPresenter, id: String) in owner.openLevel(id) },
                               refused: { (owner: BesselFountainPresenter, text: String) in owner.say(text) })
    }

    // MARK: Values read from the core

    /// The tier drawn: the core's, clamped to the look table (`QualityTierReading.drawTier`, P6).
    ///
    /// Cost: O(1).
    static func drawTier(_ core: BesselFountainExperienceCore) -> Int {
        core.drawTier(lookCount: FountainLookTable.standard.tiers.count)
    }

    /// The core's state for tests: `level` → the open level id, `solved` → "true" while the open play is solved.
    ///
    /// Cost: O(1).
    static func probeValues(_ core: BesselFountainExperienceCore) -> [String: String] {
        core.probeValues
    }

    /// The control and values of a play action of an interaction (the engine supplies the tick): a step of slot s's
    /// dial d in direction k is `fountain.step [s, 0 (mode) or 1 (level), k]`.
    ///
    /// Cost: O(1).
    nonisolated static func control(for move: BesselFountainAction) -> (control: String, values: [Double]) {
        switch move {
        case .step(let slot, let dial, let direction, _, _):
            ("fountain.step", [Double(slot), dial == .mode ? 0 : 1, Double(direction)])
        case .undo: ("play.undo", [])
        case .redo: ("play.redo", [])
        case .restart: ("play.restart", [])
        case .commit: ("play.commit", [])
        }
    }

    /// The panel identifier of element `name`: "bf." and the name.
    ///
    /// Cost: O(name).
    nonisolated static func identifier(_ name: String) -> String {
        identifierPrefix + name
    }

    /// The fourteen lit programs in draw order (`BesselFountainShaders.programOrder`), named by their fragment, for
    /// the shared `WarmProgramSet`.
    ///
    /// Cost: O(programs) closures; no compile.
    static func programSources() -> [(name: String, source: () throws -> LitProgramSource)] {
        BesselFountainShaders.programOrder.map { (classIndex: Int) in
            (name: BesselFountainShaders.fragmentName(program: classIndex),
             source: { BesselFountainShaders.programSource(classIndex: classIndex) })
        }
    }

    // MARK: Scene

    /// The snapshot of `level` at `setting` and `tier`: the kept one of that tier when its key matches, else a cache
    /// snapshot from the level's scene cache (made again for another level, Q2).
    private func compiled(_ level: BesselFountainLevel, setting: FountainSetting,
                          tier: Int) throws -> FountainSceneSnapshot {
        let key: BesselFountainMeshKey = BesselFountainMeshKey(levelID: level.id, setting: setting)
        return try scenes.value(key: key, tier: tier) {
            try cacheSlot.borrow(levelID: level.id, make: { FountainSceneCache(level: level) }) {
                (cache: inout FountainSceneCache) -> FountainSceneSnapshot in
                try cache.snapshot(setting: setting, tier: tier)
            }
        }
    }

    /// Scene compilations since creation (tests: a frame without a change compiles nothing).
    var compileCount: Int { scenes.compileCount }

    /// The panel's input view shown, nil before the first level.
    private var inputView: BesselFountainInputView? { inputHost.shown as? BesselFountainInputView }

    /// The interaction that last selected or previewed a step: the panel's input view's or the canvas'.
    private var activeInteraction: BesselFountainInteraction? {
        if activeSource == .panel, let interaction = inputView?.interaction { return interaction }
        return canvas
    }

    /// The highlight shown: the picker's slot and dial or the active interaction's selection; none while watching.
    private func shownHighlight(watching: Bool) -> FountainSelection? {
        guard !watching else { return nil }
        switch highlightOwner {
        case .picker:
            return mirror.pickedSlot.map { (slot: Int) -> FountainSelection in
                .dial(slot: slot, dial: mirror.pickedDial)
            }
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
    private func refreshScene(_ core: BesselFountainExperienceCore) throws -> FountainSceneSnapshot {
        let shown = core.shown
        let tier: Int = Self.drawTier(core)
        if interactionLevelID != shown.level.id || canvas == nil {
            let base: FountainSceneSnapshot = try compiled(shown.level, setting: shown.state.setting, tier: tier)
            canvas = BesselFountainInteraction(level: shown.level, snapshot: base, aspect: canvasAspect)
            // Set before the swap, so nothing the old view still delivers makes the interactions again.
            interactionLevelID = shown.level.id
            inputHost.installInput(BesselFountainInputView()) { [weak self] (output: FountainInteractionOutput) in
                self?.deliver(output, from: .panel)
            }
            activeSource = .canvas
            highlightOwner = .interaction
            mirror.pickedSlot = nil
            mirror.pickedDial = .level
            slot.drawnOrbit = nil
        }
        let interaction: BesselFountainInteraction? = shown.watching ? nil : activeInteraction
        let pending: FountainPendingStep? = interaction?.pending
        let setting: FountainSetting = interaction?.previewSetting(shown.state) ?? shown.state.setting
        let snapshot: FountainSceneSnapshot = try compiled(shown.level, setting: setting, tier: tier)
        currentSnapshot = snapshot
        currentLevel = shown.level
        currentSetting = setting
        currentKey = BesselFountainSnapshotKey(levelID: shown.level.id, setting: setting,
                                               selection: interaction?.selection, pending: pending,
                                               highlight: shownHighlight(watching: shown.watching), tier: tier)
        inputView?.update(level: shown.level, snapshot: snapshot, state: shown.state, tick: shown.state.lastTick)
        return snapshot
    }

    /// The comfort settings of `settings` under this presenter's switches and the system flags.
    private func comfort(_ settings: GuideSettings) -> GuideComfort {
        GuideComfort(settings: settings, reduceMotion: reduceMotion, reduceFlashing: reduceFlashing,
                     system: systemFlags())
    }

    // MARK: ExperiencePresenter: GPU

    /// Compiles the fourteen lit programs through the registry's cache and sets the effect scene up again, or makes
    /// it when a snapshot is already known. A program that fails is recorded in ``warmFailure``; the lit drawing then
    /// takes its unlit fallback on the first frame.
    ///
    /// Cost: fourteen program compiles on a cold registry (cache hits otherwise) plus the effect scene's setup.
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

    /// The effect scene around a new lit drawing of `level` at `setting` and `tier`'s look, set up on `context`.
    private func makeEffect(level: BesselFountainLevel, setting: FountainSetting, tier: Int,
                            context: RenderContext) throws -> EffectScene {
        let look: FountainLook = FountainLookTable.standard.tiers[tier]
        let made: EffectScene = try slot.install(key: currentKey, tier: tier, context: context) {
            BesselFountainLitDrawing.effectScene(level: level, setting: setting, look: look,
                                                 reduceFlashing: reduceFlashing)
        }
        drawnLevelID = level.id
        return made
    }

    /// The effect scene around the lit drawing, nil before setup and after teardown.
    var effect: EffectScene? { slot.effect }

    /// The lit drawing inside the effect scene, nil without one (tests force the fallback through its seams).
    var drawing: BesselFountainLitDrawing? { slot.drawing }

    /// Whether a frame of the lit drawing (not its fallback) has been drawn since the effect scene was made.
    var litFrameDrawn: Bool { slot.litFrameDrawn }

    /// Draws the shown play of `core` at the core's tier through the B1 steps of `LitEffectSlot` (see the file
    /// header).
    ///
    /// Cost: one lit frame; a snapshot compile only when the shown level, setting or tier changed.
    public func draw(_ core: BesselFountainExperienceCore, tier: Int, context: RenderContext,
                     frame: FrameInfo) throws {
        follow(core)
        try refreshScene(core)
        let drawTier: Int = Self.drawTier(core)
        let shown = core.shown
        let setting: FountainSetting = currentSetting ?? shown.state.setting
        // The lit drawing is bound to one level: another level gets a new effect scene.
        slot.dropIfLevelChanged(shown.level.id, drawn: &drawnLevelID, context: context)
        let scene: EffectScene = try slot.effect ?? makeEffect(level: shown.level, setting: setting, tier: drawTier,
                                                               context: context)
        guard let lit = slot.drawing else { return }
        slot.syncMesh(currentKey, meshChanged: { $0?.meshKey != $1?.meshKey },
                      update: { (drawing: BesselFountainLitDrawing) in drawing.update(setting: setting) })
        slot.syncTier(drawTier) { (effect: EffectScene) in
            BesselFountainLitDrawing.apply(FountainLookTable.standard.tiers[drawTier], reduceFlashing: reduceFlashing,
                                           to: effect)
        }
        slot.syncOrbit(canvas?.orbit) { (drawing: BesselFountainLitDrawing) in
            if let canvas { drawing.camera = canvas.camera }
        }
        let guide: GuideComfort = comfort(core.settings)
        lit.setReduceMotion(guide.reduceMotion)
        lit.setHighlight(shownHighlight(watching: shown.watching),
                         gain: FountainInputSettings.standard.highlightGain)
        lit.setClues(guide.clues)
        lit.setBeat(FountainComfortMapping.beat(frame.index, comfort: guide))
        lastCelebration = celebrationFactor(shown.state, time: frame.time)
        lit.setCelebration(factor: lastCelebration)
        advanceGestureClocks()
        try slot.renderNoting(scene, lit: lit, context: context, frame: frame) { showGuide(core) }
    }

    /// The celebration glow of `state` at frame time `time`: 1 unless solved; from the first frame that shows a solve,
    /// the shared `GuideCelebrationClock` (the reduced ramp under Reduce Motion or Reduce Flashing).
    private func celebrationFactor(_ state: BesselFountainState, time: Double) -> Double {
        celebration.factor(solved: Core.isSolved(state), fingerprint: state.fingerprint, time: time,
                           reduced: reduceMotion || reduceFlashing)
    }

    /// Advances both interactions' gesture timeouts to the event clock; a canvas output is delivered when it carries
    /// anything or changed the selection or the pending step (`BesselFountainInteraction.isQuiet(_:before:)`).
    private func advanceGestureClocks() {
        let now: Double = eventClock()
        guard now.isFinite else { return }
        inputView?.time(now: now)
        guard let before = canvas, let output = canvas?.time(now: now) else { return }
        if !BesselFountainInteraction.isQuiet(output, before: before) {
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

    /// The probes of a drawn frame: `BesselFountainFrameProbes.frameProbes` (the two left backdrop corners, `dark`);
    /// none before a frame of the lit drawing has been drawn or while it falls back to the unlit picture. They do not
    /// depend on pixels read back or on the core.
    ///
    /// Cost: O(1).
    public func probes(_ core: BesselFountainExperienceCore) -> [FrameProbe] {
        guard slot.probesAllowed else { return [] }
        return BesselFountainFrameProbes.frameProbes
    }

    // MARK: State in words

    /// Takes `core` in: the level list (Q7), the tutorial step (Q1) and the hint follow it.
    private func follow(_ core: BesselFountainExperienceCore) {
        latestCore = core
        tutorial.follow(core.progress)
        levelListView.follow(core.progress)
        hint.follow(current: core.hintKey)
    }

    /// `reading` without a leading `label` and its separator (": " or " "), else `reading` unchanged: the crown,
    /// slab and pump readings of `BesselFountainInputMap` start with their own label.
    ///
    /// Cost: O(reading). Deterministic.
    nonisolated static func unlabelled(_ reading: String, label: String) -> String {
        for separator in [": ", " "] where reading.hasPrefix(label + separator) {
            return String(reading.dropFirst(label.count + separator.count))
        }
        return reading
    }

    /// The rows of the shown play (`BesselFountainInputMap.controls`: per slot its mode element 1000 + 2s (or the
    /// fixed slot's one element), its level element 1001 + 2s skipped as a repeat of the slot's value; per crown
    /// 2000 + c, per slab 3000 + l and the pump 400). The setting is the state's, or the level's start setting for a
    /// state of another level (the controls' rule).
    ///
    /// Cost: as `BesselFountainInputMap.controls`. Deterministic.
    nonisolated static func rows(level: BesselFountainLevel, state: BesselFountainState) -> BesselFountainRows {
        var rows: BesselFountainRows = BesselFountainRows()
        let dialBase: Int = BesselFountainPicking.dialElementBase
        let crownBase: Int = BesselFountainPicking.crownElementBase
        let slabBase: Int = BesselFountainPicking.slabElementBase
        for control in BesselFountainInputMap.controls(level: level, state: state) {
            let id: Int = control.id
            if id == BesselFountainPicking.pumpID {
                rows.pump = BesselFountainReadingRow(id: 0, label: control.label,
                                                     value: unlabelled(control.value, label: control.label))
            } else if id >= slabBase {
                rows.slabs.append(BesselFountainReadingRow(id: id - slabBase, label: control.label,
                                                           value: unlabelled(control.value, label: control.label)))
            } else if id >= crownBase {
                rows.crowns.append(BesselFountainReadingRow(id: id - crownBase, label: control.label,
                                                            value: unlabelled(control.value, label: control.label)))
            } else if id >= dialBase, (id - dialBase) % 2 == 0, (id - dialBase) / 2 < level.slots.count {
                let slot: Int = (id - dialBase) / 2
                rows.slots.append(BesselFountainSlotRow(id: slot, label: BesselFountainInputMap.slotLabel(slot),
                                                        value: control.value,
                                                        adjustable: level.slots[slot].kind != .fixed))
            }
        }
        return rows
    }

    /// The summary readings of `state` on `level`: every slot, crown and lid slab, then the pump (``rows``), in
    /// level order.
    ///
    /// Cost: as ``rows(level:state:)``. Deterministic.
    nonisolated static func readings(level: BesselFountainLevel,
                                     state: BesselFountainState) -> [(label: String, value: String)] {
        let rows: BesselFountainRows = Self.rows(level: level, state: state)
        var list: [(label: String, value: String)] = []
        for row in rows.slots { list.append((label: row.label, value: row.value)) }
        for row in rows.crowns + rows.slabs { list.append((label: row.label, value: row.value)) }
        if let pump = rows.pump { list.append((label: pump.label, value: pump.value)) }
        return list
    }

    /// The status sentence of the shown play (`FountainGuideFeedback.sentence`), nil while playing.
    private static func sentence(_ core: BesselFountainExperienceCore) -> String? {
        let shown = core.shown
        return FountainGuideFeedback.sentence(for: shown.state.status, level: shown.level,
                                              setting: shown.state.setting)
    }

    /// The state in words (`PuzzleSummaryText`, prefix "Bessel Fountain."): the level, watching, every slot's,
    /// crown's and lid slab's reading and the pump, the moves, the outcome and the status sentence, then the tutorial
    /// instruction, the hint and the last message. Also refreshes the panel and the guide.
    ///
    /// Cost: O(slots + crowns + lids³) plus one judgement per reading.
    public func describe(_ core: BesselFountainExperienceCore) -> String {
        follow(core)
        _ = try? refreshScene(core)
        let shown = core.shown
        let sentence: String? = Self.sentence(core)
        mirror.status.fill(core: core, levelCount: Self.levelCount, budget: shown.level.budget, sentence: sentence,
                           message: message)
        refreshRows(core)
        let instruction: String? = tutorial.instruction(levelID: core.levelID, enabled: core.settings.tutorial)
        let watch: (level: String, step: String)? = core.watchState.flatMap { watching in
            core.watchText.map { (text: String) in (level: watching.level, step: text) }
        }
        let text: String = PuzzleSummaryText.compose(
            prefix: Self.summaryPrefix, levelNumber: core.levelNumber, levelCount: Self.levelCount,
            levelID: core.levelID, watch: watch, readings: Self.readings(level: shown.level, state: shown.state),
            moves: shown.state.movesSpent, budget: shown.level.budget,
            outcome: PuzzleCoreParts.outcomeText(core.outcome), sentence: sentence, tutorial: instruction,
            hint: hintText, message: message)
        mirror.status.summary = text
        showGuide(core)
        return text
    }

    /// Shows the guide (`PuzzleGuideText.show`, P7): the feedback (the last message, the hint, the watching text or
    /// the status sentence), over the idea card and the tutorial instruction, and the clue-fallback note.
    private func showGuide(_ core: BesselFountainExperienceCore) {
        let enabled: Bool = core.settings.tutorial
        let instruction: String? = tutorial.instruction(levelID: core.levelID, enabled: enabled)
        let card: String? = tutorial.card(levelID: core.levelID, progress: core.progress, enabled: enabled)
        let note: String? = FountainComfortMapping.notice(comfort: comfort(core.settings),
                                                          fallbackActive: drawing?.fallbackReason != nil)
        PuzzleGuideText.show(on: guideView, tutorial: instruction, card: card, status: Self.sentence(core),
                             message: message, hint: hintText, watch: core.watchText, hintLevel: core.hintLevel,
                             note: note)
    }

    // MARK: Controls

    /// The panel: the shared scaffold (status lines and buttons, sent through ``send(_:_:port:explainPlayRefusal:)``)
    /// with the slot, picker, Mode down, Mode up, Level down, Level up, crown and pump rows, the guide, the input view
    /// and the level list, each UIKit view wrapped with the shared `HostedUIView`.
    ///
    /// Cost: O(1) to make; the view's body is O(slots + crowns).
    public func makeControls(_ port: ExperienceActionPort) -> AnyView {
        self.port = port
        return AnyView(BesselFountainControls(
            mirror: mirror, guideView: guideView, inputHost: inputHost, levelListView: levelListView,
            sendAction: { [weak self] (control: String, values: [Double]) in self?.send(control, values, port: port) },
            pickSlot: { [weak self] (slot: Int) in self?.pickSlot(slot) },
            stepAction: { [weak self] (dial: FountainDial, direction: Int) in
                self?.stepPicked(dial: dial, direction: direction)
            },
            hintAction: { [weak self] in self?.requestHint() }))
    }

    /// Canvas gestures step dials.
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
        let state: BesselFountainState = core.shown.state
        guard let output = canvas?.handle(event, viewport: viewSize, snapshot: snapshot, state: state,
                                          tick: state.lastTick) else { return }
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

    /// Chooses slot `slot` for the step buttons (a picker button), which then owns the highlight (its level dial, or
    /// its one element for a fixed slot), and announces its reading; a slot outside the shown play, or watching,
    /// changes nothing. Fixed and amplitude slots may be chosen: a refused step is answered with the game's words.
    ///
    /// Cost: O(slots + modes).
    func pickSlot(_ slot: Int) {
        guard let core = latestCore, core.watchState == nil else { return }
        let level: BesselFountainLevel = core.play.level
        guard slot >= 0, slot < level.slots.count else { return }
        mirror.pickedSlot = slot
        mirror.pickedDial = level.slots[slot].kind == .fixed ? .mode : .level
        highlightOwner = .picker
        refreshPicked()
        say(BesselFountainInputMap.slotReading(slot, level: level, setting: core.playState.setting))
    }

    /// Mode down or up (dial `.mode`) and Level down or up (dial `.level`), `direction` −1 or +1:
    /// `fountain.step [s, 0 or 1, direction]` of the chosen slot, or "Select a slot first"
    /// (`BesselFountainInputMap.selectSlotFirst`) without one. The stepped dial becomes the highlighted one (a fixed
    /// slot keeps its one element).
    ///
    /// Cost: O(1) plus the action.
    func stepPicked(dial: FountainDial, direction: Int) {
        guard let port else { return }
        guard let slot = mirror.pickedSlot else {
            say(BesselFountainInputMap.selectSlotFirst)
            return
        }
        if let level = latestCore?.play.level, slot < level.slots.count, level.slots[slot].kind != .fixed {
            mirror.pickedDial = dial
        }
        send("fountain.step", [Double(slot), dial == .mode ? 0 : 1, Double(direction)], port: port)
    }

    /// Opens level `id` of the level list (`level.open [n]`); nothing without a port or for an id outside the catalog.
    ///
    /// Cost: O(1) plus the action.
    func openLevel(_ id: String) {
        guard let port, let number = Core.levelNumber(of: id) else { return }
        send("level.open", [Double(number)], port: port)
    }

    /// Handles one interaction output from `source`: the source becomes the active one (and owns the highlight) when
    /// it selects or previews a step, a selected dial makes its slot the picker's choice, every action is sent
    /// (`PuzzleMessenger.sendMoves`, Q4), every piece of feedback is shown.
    ///
    /// Cost: O(actions + feedback) plus one snapshot refresh and the rows.
    func deliver(_ output: FountainInteractionOutput, from source: PuzzleInputSource) {
        if output.selection != nil || output.pending != nil {
            activeSource = source
            highlightOwner = .interaction
        }
        if let core = latestCore, core.watchState == nil, case .dial(let slot, let dial)? = output.selection,
           slot >= 0, slot < core.play.level.slots.count {
            mirror.pickedSlot = slot
            mirror.pickedDial = dial
        }
        present(output.feedback)
        PuzzleMessenger.sendMoves(
            output.actions, port: self.port, control: { (move: BesselFountainAction) in Self.control(for: move) },
            send: { (control: String, values: [Double], held: ExperienceActionPort) -> ActionResult in
                self.send(control, values, port: held, explainPlayRefusal: false)
            },
            refused: { (result: ActionResult, move: BesselFountainAction) in
                if let feedback = self.rejection(result, move: move, source: source) { self.present(feedback) }
            })
        if let core = latestCore {
            _ = try? refreshScene(core)
            refreshRows(core)
            showGuide(core)
        }
    }

    /// Refreshes the panel rows and the choice (a selection or a pending step changes a reading without an accepted
    /// action, so the shell does not describe the core then).
    private func refreshRows(_ core: BesselFountainExperienceCore) {
        let shown = core.shown
        let rows: BesselFountainRows = Self.rows(level: shown.level, state: shown.state)
        if mirror.slots != rows.slots { mirror.slots = rows.slots }
        if mirror.crowns != rows.crowns { mirror.crowns = rows.crowns }
        if mirror.pump != rows.pump { mirror.pump = rows.pump }
        refreshPicked()
    }

    /// Refreshes the words of the choice: the chosen slot's label, or "Nothing chosen".
    private func refreshPicked() {
        let text: String = mirror.pickedSlot.map { BesselFountainInputMap.slotLabel($0) } ?? Self.nothingChosenText
        if mirror.pickedText != text { mirror.pickedText = text }
    }

    /// The interaction's feedback for a refused play action (`PuzzleCoreParts.refusedCopy`, Q5): the refused play is
    /// copied from the latest core and asked once more, which gives the typed refusal. Nil for a refusal that is not
    /// the play's.
    private func rejection(_ result: ActionResult, move: BesselFountainAction,
                           source: PuzzleInputSource) -> [FountainFeedback]? {
        let interaction: BesselFountainInteraction? = source == .panel ? inputView?.interaction : canvas
        return PuzzleCoreParts.refusedCopy(
            result, core: latestCore,
            apply: { (play: inout BesselFountainPlay) -> Result<BesselFountainState, ActionRejected> in
                play.apply(move)
            },
            answer: { (refused: ActionRejected, core: BesselFountainExperienceCore) -> [FountainFeedback]? in
                interaction?.rejected(refused, action: move, state: core.playState)
            })
    }

    /// Shows the announcements of `feedback` and logs the cue presentations.
    private func present(_ feedback: [FountainFeedback]) {
        let settings: GuideSettings = latestCore?.settings ?? .standard
        for item in feedback {
            switch item {
            case .cue(let cue):
                cues.append(FountainComfortMapping.cue(cue, comfort: comfort(settings)))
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
    /// Cost: one engine action plus O(slots + modes) for a refusal's words.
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
                                      playText: { (code: String, core: BesselFountainExperienceCore) -> String in
                                          let slot: Int? = control == "fountain.step"
                                              ? PuzzleCoreParts.index(values.first) : nil
                                          return Self.playRefusalText(code, slot: slot, level: core.play.level,
                                                                      state: core.playState)
                                      })
                              })
    }

    /// The words of a play rule refusal code `r03-g07.<reason>` (`BesselFountainInputMap.refusalText`: the
    /// level-ended text of the state for `levelEnded`, "Slot s is fixed", "Slot s plays one mode — change its level",
    /// "Slot s is at its limit, level ±L", "The pump is full — lower another slot first", the shared no-moves, undo
    /// and redo texts; the shared "not possible" text for a reason without words or an unknown code); `slot` is the
    /// stepped slot, if any (dropped when outside the level).
    ///
    /// Cost: O(slots + modes). Deterministic.
    static func playRefusalText(_ code: String, slot: Int?, level: BesselFountainLevel,
                                state: BesselFountainState) -> String {
        let head: String = FountainCodes.codePrefix + "."
        guard code.hasPrefix(head),
              let reason = FountainRejectReason(rawValue: String(code.dropFirst(head.count))) else {
            return SceneAnnouncements.notPossible
        }
        let usedSlot: Int? = slot.flatMap { $0 >= 0 && $0 < level.slots.count ? $0 : nil }
        return BesselFountainInputMap.refusalText(reason, slot: usedSlot, level: level, state: state)
            ?? SceneAnnouncements.notPossible
    }

    // MARK: Tutorial and hints

    /// The tutorial's events (`GuideTutorialState.advance`, Q1): an accepted step completes step 0; a solve of bf-001
    /// step 1; a solve of bf-002 step 2.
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
            say(FountainGuideFeedback.nothingToAcknowledge)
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
                         search: { (play: BesselFountainPlay, ladderLevel: Int) -> String in
                             FountainGuideFeedback.hintSentence(
                                 FountainGuideFeedback.hint(level: play.level, play: play, ladderLevel: ladderLevel),
                                 level: play.level)
                         },
                         shown: { [weak self] in
                             guard let self, let core = self.latestCore else { return }
                             self.showGuide(core)
                         })
    }
}

/// The control panel of Bessel Fountain: the shared `PuzzlePanelScaffold` (status lines, the shared buttons and the
/// hosted views, identifiers "bf.<name>") with one reading per slot, the slot picker, Mode down, Mode up, Level down,
/// Level up, one reading per crown and the pump's; labelled buttons only (no segmented picker).
struct BesselFountainControls: View {
    /// What the panel shows.
    let mirror: BesselFountainMirror
    /// The guide view.
    let guideView: BesselFountainGuideView
    /// The holder of the input view.
    let inputHost: SingleViewHost
    /// The level list.
    let levelListView: BesselFountainLevelListView
    /// Sends a control with its values through the presenter.
    let sendAction: (String, [Double]) -> Void
    /// Chooses a slot through the presenter.
    let pickSlot: (Int) -> Void
    /// Steps a dial of the chosen slot by a direction (−1 down, +1 up) through the presenter.
    let stepAction: (FountainDial, Int) -> Void
    /// Asks the presenter for the next hint.
    let hintAction: () -> Void

    /// The panel. The hosted views carry their own identifiers ("bf.guide", "bf.input.host", "bf.levels").
    ///
    /// Cost: O(slots + crowns).
    var body: some View {
        PuzzlePanelScaffold(mirror: mirror.status, identifier: { BesselFountainPresenter.identifier($0) },
                            hasHint: true, tagsHostedViews: false, levelCount: BesselFountainPresenter.levelCount,
                            send: sendAction, hint: hintAction, guide: HostedUIView(guideView),
                            input: HostedUIView(inputHost), levels: HostedUIView(levelListView)) {
            ForEach(mirror.slots) { (row: BesselFountainSlotRow) in
                reading(row.label, row.value, "slot.\(row.id)")
            }
            PuzzlePanelRow {
                ForEach(mirror.slots) { (row: BesselFountainSlotRow) in slotButton(row) }
            }
            Text(mirror.pickedText)
                .accessibilityIdentifier(BesselFountainPresenter.identifier("picked"))
            PuzzlePanelRow {
                button("Mode down", "mode-down") { stepAction(.mode, -1) }
                button("Mode up", "mode-up") { stepAction(.mode, 1) }
            }
            PuzzlePanelRow {
                button("Level down", "level-down") { stepAction(.level, -1) }
                button("Level up", "level-up") { stepAction(.level, 1) }
            }
            ForEach(mirror.crowns) { (row: BesselFountainReadingRow) in
                reading(row.label, row.value, "crown.\(row.id)")
            }
            if let pump = mirror.pump {
                reading(pump.label, pump.value, "pump")
            }
        }
    }

    /// The picker button of slot `row`: identifier "bf.choose.s", label "Choose Slot <s + 1>" ("Slot <s + 1>,
    /// chosen" once chosen), title "Slot <s + 1>" ("✓" appended once chosen).
    private func slotButton(_ row: BesselFountainSlotRow) -> some View {
        let chosen: Bool = mirror.pickedSlot == row.id
        let title: String = row.label + (chosen ? " \u{2713}" : "")
        return button(chosen ? "\(row.label), chosen" : "Choose \(row.label)", "choose.\(row.id)", title: title) {
            pickSlot(row.id)
        }
    }

    /// A reading element: the visible "label: value" with the VoiceOver label and value, identifier "bf.<name>".
    private func reading(_ label: String, _ value: String, _ name: String) -> some View {
        Text("\(label): \(value)")
            .accessibilityLabel(label)
            .accessibilityValue(value)
            .accessibilityIdentifier(BesselFountainPresenter.identifier(name))
    }

    /// The shared `PuzzlePanelButton` with accessibility label `label`, identifier "bf.<name>" and visible `title`
    /// (the label when nil).
    private func button(_ label: String, _ name: String, title: String? = nil,
                        action: @escaping () -> Void) -> some View {
        PuzzlePanelButton(label, identifier: BesselFountainPresenter.identifier(name), title: title,
                          action: action)
    }
}
#endif
