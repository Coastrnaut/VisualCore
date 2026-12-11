// PhasePrismPresenter — feature R03-G08-10 (T-R03G0810-021, FR-R03G0810-002, 004, research R7; plan "Context
// lifecycle"; contract specs/r03-g08-10-implementation-lock-and-device-read/contracts/api.md). The adapter of Phase
// Prism to the shared experience host, in the shape of Bessel Fountain's presenter (R03-G07-10) and written on the
// shared presenter pieces only: R03-G04-10's `TierSnapshotCache`, `PuzzleCoreParts`, `PuzzleSummaryText`,
// `WarmProgramSet`, `LitEffectSlot`, `PuzzleStatusMirror`, `PuzzlePanelScaffold`, `PuzzleMessenger` and
// `PuzzleHintSearch`, R03-G05-10's P6 … P8 (`QualityTierReading.drawTier`, `PuzzleHintSearch.requestNext`,
// `PuzzleGuideText.show`, `CueLog`, `PuzzleStatusMirror.fill`), R03-G06-10's Q1 … Q8 (`GuideTutorialState`,
// `LevelSceneCacheSlot`, `SingleViewHost.installInput`, `PuzzleMessenger.sendMoves`, `PuzzleCoreParts.refusedCopy`,
// `PuzzleCoreParts.index` and `presenterRefusal`, `LevelListView.follow`, `PuzzleGuideWiring`) and R03-G07-10's B1
// (`LitEffectSlot.dropIfLevelChanged`, `syncMesh`, `syncTier`, `syncOrbit` and `renderNoting`). It adds no rule, look
// or shader: it routes the R03-G08-04 … 09 pieces.
//
// Drawing: the shown play is the open level's play, or the watched copy while watching. The presenter keeps a
// `PrismSceneSnapshot` of the shown level at the shown setting (the pending step of the active interaction previewed,
// `PhasePrismInteraction.previewSetting`) and tier `core.drawTier`, in a `TierSnapshotCache` whose key is the level and
// the setting: the scene compiler reads only the level, the setting and the tier, and the selection, the pending step
// and the highlight are uniforms or decide the setting, so a key that differs only in them compiles nothing (the
// slot's drawn key holds all of level, setting, selection, pending step, highlight and tier). One snapshot is kept per
// tier; the `PrismSceneCache` it is made from lives in a `LevelSceneCacheSlot` and is made again when the shown level
// changes. That snapshot feeds the picking of both interactions and the panel's input view. The frame is drawn by
// `PhasePrismLitDrawing` inside the shared `EffectScene` (`effectScene(level:setting:look:palette:reduceFlashing:)`,
// the palette `PrismPalette(name:)` of the level's curriculum entry: the level and the core carry none) held by a
// `LitEffectSlot` (`requiresLitFrame` true), through the five B1 steps: another level drops the effect scene
// (`dropIfLevelChanged`: the drawing is bound to one level and one palette), a changed setting is handed over with
// `update(setting:)` (`syncMesh`), a changed tier with `apply(_:reduceFlashing:to:)` (`syncTier`: look, uniforms and
// the glow graph), the camera is the canvas interaction's bounded orbit (`syncOrbit`), then the uniforms (Reduce
// Motion, the highlight with `PrismInputSettings.standard.highlightGain`, the clues of `GuideComfort`, the beat — the
// frame index, held at 0 under Reduce Motion by `PrismComfortMapping.beat` — and the solve celebration of the shared
// `GuideCelebrationClock`) and the render that notes the frame and refreshes the guide when the fallback state flips
// (`renderNoting`).
//
// Lifecycle: `setup` compiles the eighteen lit programs (`PhasePrismShaders.programOrder`: the backdrop, frame, cages,
// chambers, sources, rings and lights classes, the four highlight variants and the seven clue variants) through the
// registry's program cache with a `WarmProgramSet`, so the first frame finds them cached, and sets the effect scene up
// again (or makes it, when a snapshot is already known: the shell describes the prepared core before the host exists).
// A lit program that fails is the lit drawing's own fail-closed fallback: it sets `fallbackReason` and hands drawing to
// `PhasePrismGeometryDrawing` (the unlit R03-G08-04 picture); no probe is declared then and the guide notes it while
// clues are on (`PrismComfortMapping.notice`). Tests force it through the drawing's seams (``drawing`` →
// `failAfterBuildsForTesting` or `failSetupForTesting`). `teardown` tears the effect scene down (every buffer, program
// and target, the fallback's too), releases the warmed programs and drops the drawing; the next `setup` or frame
// builds it again. `shedCaches` (the memory warning) releases the drawing's GPU objects (`releaseGPU`, rebuilt from its
// CPU state on the next frame), drops the kept snapshots of every other tier and the scene cache
// (`LevelSceneCacheSlot.drop()`). A scene compile error propagates from `draw` (the shell's failure view).
//
// Input: canvas touches go to the presenter's `PhasePrismInteraction` (a value, held as a `var`; picking with the kept
// snapshot and the view size); the panel holds `PhasePrismInputView` (hardware keys, VoiceOver and Switch Control
// chambers, sources, rings and cages) in a shared `SingleViewHost` ("pp.input.host", installed with `installInput`),
// with its own interaction of the same level. Every action either produces is sent through the
// `ExperienceActionPort` (the engine supplies the tick) by `PuzzleMessenger.sendMoves`; a rule refusal of a play
// action is turned into feedback by `PhasePrismInteraction.rejected(_:action:state:)` with the refusal of a copy of the
// refused play (`PuzzleCoreParts.refusedCopy`), other refusals into words (`PuzzleCoreParts.presenterRefusal`, the
// play's through `PhasePrismInputMap.refusalText`). The latest source to select or preview a step owns the highlight
// and the preview. Both interactions are made again when the shown level changes.
//
// Panel: the shared `PuzzlePanelScaffold` (identifiers "pp.…": level, moves (the budget), status, message, the shared
// Undo, Redo, Restart, Check ("pp.commit"), Hint, level, watching and settings buttons) with Phase Prism's rows: per
// chamber its reading ("pp.chamber.i"), per packet its source's ("pp.packet.p"), the chamber picker (one button per
// chamber, "pp.choose-chamber.i", rows of six), the packet picker (one button per packet, "pp.choose-packet.p";
// labelled buttons, no segmented picker), the choice ("pp.picked"), Phase − ("pp.phase-minus": `prism.phase [c, −1]`
// of the chosen chamber), Phase + ("pp.phase-plus": `[c, 1]`), Harmonic − ("pp.harmonic-minus": `prism.harmonic
// [p, −1]` of the chosen packet) and Harmonic + ("pp.harmonic-plus": `[p, 1]`), then per target ring its reading
// ("pp.ring.r") and per trap its cage's ("pp.cage.t"). Then the guide view ("pp.guide", feedback sentence first, the
// clue-fallback note), the input host and the level list ("pp.levels"). The pickers' choice follows the interactions
// too: a dial an interaction selects becomes the chosen chamber or packet, so the step buttons act on what was chosen
// last by any source. Hints are the core's ladder (`hint.next`); the hint sentence of the ladder's level is searched
// off the main actor.
//
// Words: the summary (`PuzzleSummaryText`, prefix "Phase Prism.") reads every chamber (place, kind, arm and pointer),
// every packet's source (colour, lane and harmonic), every target ring (needed, has, lit or dim) and every trap's cage
// (dark or lit) — the accessibility readings of `PhasePrismInputMap.controls` — then the moves, the outcome and
// `PrismGuideFeedback.sentence`.
//
// Probes (FR-R03G0810-004): `PhasePrismFrameProbes.frameProbes` of the Scene target (backdrop-top-left and
// backdrop-bottom-left, `dark`): the lit drawing clears black and its backdrop is dark at every tier. None before a
// frame of the lit drawing has been drawn or while it falls back (`LitEffectSlot.probesAllowed`). `probeValues(_:)`
// gives the core's state for tests as the pairs `level` → "pp-001", `solved` → "false".
//
// No purchase, store, network or clock-driven rule: only presentation reads the event clock (the gesture timeouts).
#if os(iOS)
import Foundation
import PhasePrismCore
import PhasePrismScene
import SwiftUI
import UIKit
import VisualCoreEffects
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreUI

/// One reading row of the panel or the summary: a chamber, a packet's source, a target ring or a trap's cage.
struct PhasePrismReadingRow: Equatable, Identifiable {
    /// The index within its kind (chamber i, packet p, ring r, trap t).
    let id: Int
    /// The spoken label, for example "Chamber 1", "Packet 2", "Bead for packet 1 at layer 2, lane 0" or "Trap at
    /// layer 3, lane 1".
    let label: String
    /// The reading without its label, for example "layer 2, lanes 0 and 1; adjustable; arm 1; pointer right, 1 of 4".
    let value: String
    /// Whether the dial can be turned (an adjustable chamber or a packet with more than one harmonic); false for a
    /// ring or a cage. A locked dial may still be chosen: a step answers with its refusal.
    let adjustable: Bool
}

/// The readings of one shown play, in `PhasePrismInputMap.controls` order: chambers, packets, rings, cages.
struct PhasePrismRows: Equatable {
    /// The chamber rows, chamber order.
    var chambers: [PhasePrismReadingRow] = []
    /// The packet (source) rows, packet order.
    var packets: [PhasePrismReadingRow] = []
    /// The target ring rows, packet then bead order.
    var rings: [PhasePrismReadingRow] = []
    /// The trap cage rows, level order.
    var cages: [PhasePrismReadingRow] = []
}

/// What the controls show: the shared status lines plus Phase Prism's chamber, packet, ring and cage rows and the
/// pickers' choice.
@MainActor
@Observable
final class PhasePrismMirror {
    /// The shared status the panel scaffold reads (level, moves, status, message, watching, settings, summary).
    let status: PuzzleStatusMirror = PuzzleStatusMirror()
    /// The chamber rows of the shown level, chamber order.
    var chambers: [PhasePrismReadingRow] = []
    /// The packet rows of the shown level, packet order.
    var packets: [PhasePrismReadingRow] = []
    /// The target ring rows of the shown level.
    var rings: [PhasePrismReadingRow] = []
    /// The trap cage rows of the shown level.
    var cages: [PhasePrismReadingRow] = []
    /// The chamber chosen for Phase − and Phase +, nil without one.
    var pickedChamber: Int?
    /// The packet chosen for Harmonic − and Harmonic +, nil without one.
    var pickedPacket: Int?
    /// The dial chosen last (the one the picker highlights), nil without one.
    var pickedDial: PrismVariable?
    /// The words of the choice, for example "Chamber 1, Packet 2" ("Nothing chosen" without one).
    var pickedText: String = PhasePrismPresenter.nothingChosenText
}

/// The part of a drawn scene that decides its meshes: the shown level and the shown setting.
struct PhasePrismMeshKey: Hashable {
    /// The level id.
    let levelID: String
    /// The setting drawn (the pending step previewed).
    let setting: PrismSetting
}

/// The key of a drawn scene: the shown level and setting, the selection, the pending step, the highlight and the
/// tier.
struct PhasePrismSnapshotKey: Equatable {
    /// The level id.
    let levelID: String
    /// The setting drawn (the pending step previewed).
    let setting: PrismSetting
    /// The active interaction's selection, nil without one (it decides nothing compiled).
    let selection: PrismSelection?
    /// The pending step previewed, nil without one (it decided `setting`).
    let pending: PrismPendingStep?
    /// The dial, ring or cage highlighted (a uniform only), nil without one.
    let highlight: PrismSelection?
    /// The quality tier, 0 … 3.
    let tier: Int

    /// The key without the selection, the pending step, the highlight and the tier: the part that decides the meshes
    /// of one tier.
    var meshKey: PhasePrismMeshKey {
        PhasePrismMeshKey(levelID: levelID, setting: setting)
    }
}

/// The presenter of Phase Prism (see the file header): the lit drawing with its unlit fallback, the input view, the
/// guide and the level list over a `PhasePrismExperienceCore`.
///
/// Cost: a frame draws the lit scene (one draw per part plus the backdrop) and compiles a snapshot only when the shown
/// level, setting or tier changed; a description is O(chambers + rings + traps) plus one readout per packet.
/// Deterministic apart from the event clock of the gesture timeouts and when an off-main hint search finishes.
@MainActor
public final class PhasePrismPresenter: ExperiencePresenter {
    /// The pure core this presenter draws.
    public typealias Core = PhasePrismExperienceCore

    /// Who draws the highlight: the interaction that last selected or previewed, or the panel's pickers.
    enum HighlightOwner: Equatable {
        /// The active interaction's selection.
        case interaction
        /// The pickers' last chosen dial.
        case picker
    }

    /// The dial kind a step button turns.
    enum StepDial: Equatable {
        /// A chamber's phase dial (`prism.phase`).
        case phase
        /// A packet's harmonic dial (`prism.harmonic`).
        case harmonic
    }

    /// The most cue presentations kept in ``cueLog``.
    nonisolated static let cueLogLimit: Int = 64
    /// The level count, 100.
    nonisolated static let levelCount: Int = PhasePrismExperienceCore.levelNumbers.upperBound
    /// The prefix of every panel identifier: "pp." (the guide's "pp.guide…" and the list's "pp.levels…" share it).
    nonisolated static let identifierPrefix: String = "pp."
    /// The identifier of the input view's holder.
    static let inputHostIdentifier: String = "pp.input.host"
    /// The summary's first words.
    nonisolated static let summaryPrefix: String = "Phase Prism."
    /// The play move controls (the tutorial's first step).
    nonisolated static let moveControls: Set<String> = ["prism.phase", "prism.harmonic"]
    /// The tutorial's two levels.
    nonisolated static let tutorialLevels: (first: String, second: String) = ("pp-001", "pp-002")
    /// The prefixes of the play controls (a refusal of another control is "not possible").
    nonisolated static let playPrefixes: [String] = ["prism.", "play."]
    /// The words of the pickers without a chosen chamber or packet.
    nonisolated static let nothingChosenText: String = "Nothing chosen"
    /// The chamber picker buttons per panel row (a level has up to 24 chambers).
    nonisolated static let pickerRowWidth: Int = 6

    /// Whether Reduce Motion is on.
    let reduceMotion: Bool
    /// Whether Reduce Flashing is on.
    let reduceFlashing: Bool
    /// What the controls show.
    let mirror: PhasePrismMirror = PhasePrismMirror()
    /// The guide panel (tutorial, idea card, feedback, note; "pp.guide").
    let guideView: PhasePrismGuideView = PhasePrismGuideView()
    /// The level list ("pp.levels").
    let levelListView: PhasePrismLevelListView =
        PhasePrismLevelListView(list: PrismLevelList(progress: .fresh), progress: .fresh)
    /// The holder of the panel's input view ("pp.input.host"), swapped per level; the old view's gesture is cancelled.
    let inputHost: SingleViewHost = SingleViewHost(identifier: PhasePrismPresenter.inputHostIdentifier)
    /// The effect scene around the lit drawing with what it was drawn with (shared, L8; frame steps B1).
    let slot: LitEffectSlot<EffectScene, PhasePrismLitDrawing, PhasePrismSnapshotKey> =
        LitEffectSlot(requiresLitFrame: true, lit: { (scene: EffectScene) -> PhasePrismLitDrawing? in
            PhasePrismLitDrawing.litDrawing(of: scene)
        })
    /// The system flags read for the clues (tests replace it).
    var systemFlags: @MainActor () -> GuideSystemFlags = {
        GuideSystemFlags(differentiateWithoutColor: UIAccessibility.shouldDifferentiateWithoutColor)
    }
    /// The event clock of the gesture timeouts, the `UITouch.timestamp` clock (tests replace it).
    var eventClock: @MainActor () -> Double = { ProcessInfo.processInfo.systemUptime }

    /// The canvas interaction of the shown level (a value, mutated in place); nil before the first core.
    private(set) var canvas: PhasePrismInteraction?
    /// The level id the interactions belong to.
    private(set) var interactionLevelID: String?
    /// The source that last selected or previewed a step.
    private(set) var activeSource: PuzzleInputSource = .canvas
    /// Who draws the highlight.
    private(set) var highlightOwner: HighlightOwner = .interaction
    /// The latest core seen.
    private(set) var latestCore: PhasePrismExperienceCore?
    /// The last canvas size in points (the aspect a new canvas interaction is framed for); nil before a touch.
    private var canvasSize: Vec2?
    /// The kept snapshot per tier, keyed by level and setting (shared, L4).
    private var scenes: TierSnapshotCache<PhasePrismMeshKey, PrismSceneSnapshot> = TierSnapshotCache()
    /// The scene cache of the level last compiled (shared, Q2); empty before the first compile and after `shedCaches`.
    private let cacheSlot: LevelSceneCacheSlot<PrismSceneCache> = LevelSceneCacheSlot()
    /// The snapshot shown now (picking and the input view).
    private(set) var currentSnapshot: PrismSceneSnapshot?
    /// The level of ``currentSnapshot``.
    private(set) var currentLevel: PhasePrismLevel?
    /// The setting of ``currentSnapshot`` (the pending step previewed).
    private(set) var currentSetting: PrismSetting?
    /// The key of ``currentSnapshot`` with the shown selection, pending step and highlight.
    private(set) var currentKey: PhasePrismSnapshotKey?
    /// The level the effect scene's lit drawing was made for.
    private var drawnLevelID: String?
    /// The programs compiled in `setup`, released in `teardown` (shared, L7).
    private var warm: WarmProgramSet = WarmProgramSet()
    /// The port of the controls (set by `makeControls`, `send` and `pointer`).
    private weak var port: ExperienceActionPort?
    /// The tutorial step and the dismissed idea cards (shared, Q1).
    private var tutorial: GuideTutorialState<PrismTutorial> = GuideTutorialState(
        moveControls: PhasePrismPresenter.moveControls, first: PhasePrismPresenter.tutorialLevels.first,
        second: PhasePrismPresenter.tutorialLevels.second)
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
    private var cues: CueLog<GuideCuePresentation> = CueLog(limit: PhasePrismPresenter.cueLogLimit)
    /// The presentations of the refusal cues, oldest first (tests and diagnostics).
    var cueLog: [GuideCuePresentation] { cues.entries }

    /// A presenter with the given accessibility settings.
    ///
    /// Cost: O(1). Deterministic.
    init(reduceMotion: Bool, reduceFlashing: Bool) {
        self.reduceMotion = reduceMotion
        self.reduceFlashing = reduceFlashing
        PuzzleGuideWiring.wire(self, guide: guideView, levels: levelListView,
                               acknowledge: { (owner: PhasePrismPresenter) in owner.acknowledge() },
                               hint: { (owner: PhasePrismPresenter) in owner.requestHint() },
                               open: { (owner: PhasePrismPresenter, id: String) in owner.openLevel(id) },
                               refused: { (owner: PhasePrismPresenter, text: String) in owner.say(text) })
    }

    // MARK: Values read from the core

    /// The tier drawn: the core's, clamped to the look table (`QualityTierReading.drawTier`, P6).
    ///
    /// Cost: O(1).
    static func drawTier(_ core: PhasePrismExperienceCore) -> Int {
        core.drawTier(lookCount: PrismLookTable.standard.looks.count)
    }

    /// The core's state for tests: `level` → the open level id, `solved` → "true" while the open play is solved.
    ///
    /// Cost: O(1).
    static func probeValues(_ core: PhasePrismExperienceCore) -> [String: String] {
        core.probeValues
    }

    /// The control and values of a play action of an interaction (the engine supplies the tick): a phase step of
    /// chamber c in direction k is `prism.phase [c, k]`, a harmonic step of packet p is `prism.harmonic [p, k]`.
    ///
    /// Cost: O(1).
    nonisolated static func control(for action: PhasePrismAction) -> (control: String, values: [Double]) {
        switch action {
        case .phase(let chamber, let direction, _): ("prism.phase", [Double(chamber), Double(direction)])
        case .harmonic(let packet, let direction, _): ("prism.harmonic", [Double(packet), Double(direction)])
        case .undo: ("play.undo", [])
        case .redo: ("play.redo", [])
        case .restart: ("play.restart", [])
        case .commit: ("play.commit", [])
        }
    }

    /// The panel identifier of element `name`: "pp." and the name.
    ///
    /// Cost: O(name).
    nonisolated static func identifier(_ name: String) -> String {
        identifierPrefix + name
    }

    /// The eighteen lit programs in draw order (`PhasePrismShaders.programOrder`), named by their fragment, for the
    /// shared `WarmProgramSet`.
    ///
    /// Cost: O(programs) closures; no compile.
    static func programSources() -> [(name: String, source: () throws -> LitProgramSource)] {
        PhasePrismShaders.programOrder.map { (classIndex: Int) in
            (name: PhasePrismShaders.fragmentName(program: classIndex),
             source: { PhasePrismShaders.programSource(classIndex: classIndex) })
        }
    }

    /// The palette of level `levelID`: `PrismPalette(name:)` of its curriculum entry's palette name (the level and the
    /// core carry no palette); quartz when the bundled catalog cannot be read or has no such entry.
    ///
    /// Cost: O(levels) after the catalog's first load (cached per process). Deterministic.
    nonisolated static func palette(levelID: String) -> PrismPalette {
        guard let catalog = try? PhasePrismGame.loadCatalog() else { return .quartz }
        for entry in catalog.entries where entry.level.id == levelID {
            return PrismPalette(name: entry.palette)
        }
        return .quartz
    }

    // MARK: Scene

    /// The snapshot of `level` at `setting` and `tier`: the kept one of that tier when its key matches, else a cache
    /// snapshot from the level's scene cache (made again for another level, Q2).
    private func compiled(_ level: PhasePrismLevel, setting: PrismSetting, tier: Int) throws -> PrismSceneSnapshot {
        let key: PhasePrismMeshKey = PhasePrismMeshKey(levelID: level.id, setting: setting)
        return try scenes.value(key: key, tier: tier) {
            try cacheSlot.borrow(levelID: level.id, make: { PrismSceneCache(level: level) }) {
                (cache: inout PrismSceneCache) -> PrismSceneSnapshot in
                try cache.snapshot(setting: setting, tier: tier)
            }
        }
    }

    /// Scene compilations since creation (tests: a frame without a change compiles nothing).
    var compileCount: Int { scenes.compileCount }

    /// The panel's input view shown, nil before the first level.
    private var inputView: PhasePrismInputView? { inputHost.shown as? PhasePrismInputView }

    /// The interaction that last selected or previewed a step: the panel's input view's or the canvas'.
    private var activeInteraction: PhasePrismInteraction? {
        if activeSource == .panel, let interaction = inputView?.interaction { return interaction }
        return canvas
    }

    /// The highlight shown: the pickers' last chosen dial or the active interaction's selection; none while watching.
    private func shownHighlight(watching: Bool) -> PrismSelection? {
        guard !watching else { return nil }
        switch highlightOwner {
        case .picker:
            return mirror.pickedDial.map { (dial: PrismVariable) -> PrismSelection in .dial(dial) }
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
    private func refreshScene(_ core: PhasePrismExperienceCore) throws -> PrismSceneSnapshot {
        let shown = core.shown
        let tier: Int = Self.drawTier(core)
        if interactionLevelID != shown.level.id || canvas == nil {
            let base: PrismSceneSnapshot = try compiled(shown.level, setting: shown.state.setting, tier: tier)
            canvas = PhasePrismInteraction(level: shown.level, snapshot: base, aspect: canvasAspect)
            // Set before the swap, so nothing the old view still delivers makes the interactions again.
            interactionLevelID = shown.level.id
            inputHost.installInput(PhasePrismInputView()) { [weak self] (output: PrismInteractionOutput) in
                self?.deliver(output, from: .panel)
            }
            activeSource = .canvas
            highlightOwner = .interaction
            mirror.pickedChamber = nil
            mirror.pickedPacket = nil
            mirror.pickedDial = nil
            slot.drawnOrbit = nil
        }
        let interaction: PhasePrismInteraction? = shown.watching ? nil : activeInteraction
        let pending: PrismPendingStep? = interaction?.pending
        let setting: PrismSetting = interaction?.previewSetting(shown.state) ?? shown.state.setting
        let snapshot: PrismSceneSnapshot = try compiled(shown.level, setting: setting, tier: tier)
        currentSnapshot = snapshot
        currentLevel = shown.level
        currentSetting = setting
        currentKey = PhasePrismSnapshotKey(levelID: shown.level.id, setting: setting,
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

    /// Compiles the eighteen lit programs through the registry's cache and sets the effect scene up again, or makes
    /// it when a snapshot is already known. A program that fails is recorded in ``warmFailure``; the lit drawing then
    /// takes its unlit fallback on the first frame.
    ///
    /// Cost: eighteen program compiles on a cold registry (cache hits otherwise) plus the effect scene's setup.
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

    /// The effect scene around a new lit drawing of `level` at `setting`, `tier`'s look and the level's palette, set
    /// up on `context`.
    private func makeEffect(level: PhasePrismLevel, setting: PrismSetting, tier: Int,
                            context: RenderContext) throws -> EffectScene {
        let look: PrismLook = PrismLookTable.standard.looks[tier]
        let palette: PrismPalette = Self.palette(levelID: level.id)
        let made: EffectScene = try slot.install(key: currentKey, tier: tier, context: context) {
            try PhasePrismLitDrawing.effectScene(level: level, setting: setting, look: look, palette: palette,
                                                 reduceFlashing: reduceFlashing)
        }
        drawnLevelID = level.id
        return made
    }

    /// The effect scene around the lit drawing, nil before setup and after teardown.
    var effect: EffectScene? { slot.effect }

    /// The lit drawing inside the effect scene, nil without one (tests force the fallback through its seams).
    var drawing: PhasePrismLitDrawing? { slot.drawing }

    /// Whether a frame of the lit drawing (not its fallback) has been drawn since the effect scene was made.
    var litFrameDrawn: Bool { slot.litFrameDrawn }

    /// Draws the shown play of `core` at the core's tier through the B1 steps of `LitEffectSlot` (see the file
    /// header).
    ///
    /// Cost: one lit frame; a snapshot compile only when the shown level, setting or tier changed.
    public func draw(_ core: PhasePrismExperienceCore, tier: Int, context: RenderContext,
                     frame: FrameInfo) throws {
        follow(core)
        try refreshScene(core)
        let drawTier: Int = Self.drawTier(core)
        let shown = core.shown
        let setting: PrismSetting = currentSetting ?? shown.state.setting
        // The lit drawing is bound to one level (and its palette): another level gets a new effect scene.
        slot.dropIfLevelChanged(shown.level.id, drawn: &drawnLevelID, context: context)
        let scene: EffectScene = try slot.effect ?? makeEffect(level: shown.level, setting: setting, tier: drawTier,
                                                               context: context)
        guard let lit = slot.drawing else { return }
        slot.syncMesh(currentKey, meshChanged: { $0?.meshKey != $1?.meshKey },
                      update: { (drawing: PhasePrismLitDrawing) in drawing.update(setting: setting) })
        slot.syncTier(drawTier) { (effect: EffectScene) in
            PhasePrismLitDrawing.apply(PrismLookTable.standard.looks[drawTier], reduceFlashing: reduceFlashing,
                                       to: effect)
        }
        slot.syncOrbit(canvas?.orbit) { (drawing: PhasePrismLitDrawing) in
            if let canvas { drawing.camera = canvas.camera }
        }
        let guide: GuideComfort = comfort(core.settings)
        lit.setReduceMotion(guide.reduceMotion)
        lit.setHighlight(shownHighlight(watching: shown.watching), gain: PrismInputSettings.standard.highlightGain)
        lit.setClues(guide.clues)
        lit.setBeat(PrismComfortMapping.beat(frame.index, comfort: guide))
        lastCelebration = celebrationFactor(shown.state, time: frame.time)
        lit.setCelebration(factor: lastCelebration)
        advanceGestureClocks()
        try slot.renderNoting(scene, lit: lit, context: context, frame: frame) { showGuide(core) }
    }

    /// The celebration glow of `state` at frame time `time`: 1 unless solved; from the first frame that shows a solve,
    /// the shared `GuideCelebrationClock` (the reduced ramp under Reduce Motion or Reduce Flashing).
    private func celebrationFactor(_ state: PrismPlayState, time: Double) -> Double {
        celebration.factor(solved: Core.isSolved(state), fingerprint: state.fingerprint, time: time,
                           reduced: reduceMotion || reduceFlashing)
    }

    /// Advances both interactions' gesture timeouts to the event clock; a canvas output is delivered when it carries
    /// anything or changed the selection or the pending step (`PhasePrismInteraction.isQuiet(_:before:)`).
    private func advanceGestureClocks() {
        let now: Double = eventClock()
        guard now.isFinite else { return }
        inputView?.time(now: now)
        guard let before = canvas, let output = canvas?.time(now: now) else { return }
        if !PhasePrismInteraction.isQuiet(output, before: before) {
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

    /// The probes of a drawn frame: `PhasePrismFrameProbes.frameProbes` (the two left backdrop corners, `dark`); none
    /// before a frame of the lit drawing has been drawn or while it falls back to the unlit picture. They do not
    /// depend on pixels read back or on the core.
    ///
    /// Cost: O(1).
    public func probes(_ core: PhasePrismExperienceCore) -> [FrameProbe] {
        guard slot.probesAllowed else { return [] }
        return PhasePrismFrameProbes.frameProbes
    }

    // MARK: State in words

    /// Takes `core` in: the level list (Q7), the tutorial step (Q1) and the hint follow it.
    private func follow(_ core: PhasePrismExperienceCore) {
        latestCore = core
        tutorial.follow(core.progress)
        levelListView.follow(core.progress)
        hint.follow(current: core.hintKey)
    }

    /// The rows of the shown play (`PhasePrismInputMap.controls`: per chamber element i, per source 100 + p, per
    /// target ring 1000 + r and per trap cage 2000 + t, each with its label and its value without the label). The
    /// setting is the state's, or the level's start setting for a state of another level (the controls' rule).
    ///
    /// Cost: as `PhasePrismInputMap.controls` (one readout per packet plus O(chambers + rings + traps)).
    /// Deterministic.
    nonisolated static func rows(level: PhasePrismLevel, state: PrismPlayState) -> PhasePrismRows {
        var rows: PhasePrismRows = PhasePrismRows()
        let sourceBase: Int = PhasePrismPicking.sourceBase
        let ringBase: Int = PhasePrismPicking.ringElementBase
        let cageBase: Int = PhasePrismPicking.cageElementBase
        for control in PhasePrismInputMap.controls(level: level, state: state) {
            let id: Int = control.id
            if id >= cageBase {
                rows.cages.append(PhasePrismReadingRow(id: id - cageBase, label: control.label, value: control.value,
                                                       adjustable: false))
            } else if id >= ringBase {
                rows.rings.append(PhasePrismReadingRow(id: id - ringBase, label: control.label, value: control.value,
                                                       adjustable: false))
            } else if id >= sourceBase, id - sourceBase < level.packets.count {
                let packet: Int = id - sourceBase
                rows.packets.append(PhasePrismReadingRow(id: packet, label: control.label, value: control.value,
                                                         adjustable: level.packets[packet].isAdjustable))
            } else if id >= 0, id < level.chambers.count {
                rows.chambers.append(PhasePrismReadingRow(id: id, label: control.label, value: control.value,
                                                          adjustable: level.chambers[id].adjustable))
            }
        }
        return rows
    }

    /// The summary readings of `state` on `level`: every chamber, packet, target ring and trap cage (``rows``), in
    /// that order.
    ///
    /// Cost: as ``rows(level:state:)``. Deterministic.
    nonisolated static func readings(level: PhasePrismLevel,
                                     state: PrismPlayState) -> [(label: String, value: String)] {
        let rows: PhasePrismRows = Self.rows(level: level, state: state)
        return (rows.chambers + rows.packets + rows.rings + rows.cages).map { (row: PhasePrismReadingRow) in
            (label: row.label, value: row.value)
        }
    }

    /// The status sentence of the shown play (`PrismGuideFeedback.sentence`: the watched copy while watching, else the
    /// open play), nil while playing with moves left.
    private static func sentence(_ core: PhasePrismExperienceCore) -> String? {
        let play: PhasePrismPlay = core.watchState?.play ?? core.play
        return PrismGuideFeedback.sentence(for: play, level: play.level)
    }

    /// The state in words (`PuzzleSummaryText`, prefix "Phase Prism."): the level, watching, every chamber's,
    /// packet's, target ring's and trap cage's reading, the moves, the outcome and the status sentence, then the
    /// tutorial instruction, the hint and the last message. Also refreshes the panel and the guide.
    ///
    /// Cost: O(chambers + rings + traps) plus one readout per packet.
    public func describe(_ core: PhasePrismExperienceCore) -> String {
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
            moves: shown.state.moves, budget: shown.level.budget,
            outcome: PuzzleCoreParts.outcomeText(core.outcome), sentence: sentence, tutorial: instruction,
            hint: hintText, message: message)
        mirror.status.summary = text
        showGuide(core)
        return text
    }

    /// Shows the guide (`PuzzleGuideText.show`, P7): the feedback (the last message, the hint, the watching text or
    /// the status sentence), over the idea card and the tutorial instruction, and the clue-fallback note.
    private func showGuide(_ core: PhasePrismExperienceCore) {
        let enabled: Bool = core.settings.tutorial
        let instruction: String? = tutorial.instruction(levelID: core.levelID, enabled: enabled)
        let card: String? = tutorial.card(levelID: core.levelID, progress: core.progress, enabled: enabled)
        let note: String? = PrismComfortMapping.notice(comfort: comfort(core.settings),
                                                       fallbackActive: drawing?.fallbackReason != nil)
        PuzzleGuideText.show(on: guideView, tutorial: instruction, card: card, status: Self.sentence(core),
                             message: message, hint: hintText, watch: core.watchText, hintLevel: core.hintLevel,
                             note: note)
    }

    // MARK: Controls

    /// The panel: the shared scaffold (status lines and buttons, sent through ``send(_:_:port:explainPlayRefusal:)``)
    /// with the chamber and packet readings, the chamber and packet pickers, Phase −, Phase +, Harmonic −, Harmonic +,
    /// the ring and cage readings, the guide, the input view and the level list, each UIKit view wrapped with the
    /// shared `HostedUIView`.
    ///
    /// Cost: O(1) to make; the view's body is O(chambers + packets + rings + traps).
    public func makeControls(_ port: ExperienceActionPort) -> AnyView {
        self.port = port
        return AnyView(PhasePrismControls(
            mirror: mirror, guideView: guideView, inputHost: inputHost, levelListView: levelListView,
            sendAction: { [weak self] (control: String, values: [Double]) in self?.send(control, values, port: port) },
            pickChamber: { [weak self] (chamber: Int) in self?.pickChamber(chamber) },
            pickPacket: { [weak self] (packet: Int) in self?.pickPacket(packet) },
            stepAction: { [weak self] (dial: StepDial, direction: Int) in
                self?.stepPicked(dial: dial, direction: direction)
            },
            hintAction: { [weak self] in self?.requestHint() }))
    }

    /// Canvas gestures turn chamber and harmonic dials.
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
        let state: PrismPlayState = core.shown.state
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

    /// Chooses chamber `chamber` for Phase − and Phase + (a picker button); its phase dial then owns the highlight,
    /// and its reading is announced (`PhasePrismInputMap.chamberReading`). A chamber outside the shown play, or
    /// watching, changes nothing. A fixed chamber may be chosen: a refused step is answered with the game's words.
    ///
    /// Cost: O(1) plus one reading.
    func pickChamber(_ chamber: Int) {
        guard let core = latestCore, core.watchState == nil else { return }
        let level: PhasePrismLevel = core.play.level
        guard chamber >= 0, chamber < level.chambers.count else { return }
        mirror.pickedChamber = chamber
        mirror.pickedDial = .chamber(chamber)
        highlightOwner = .picker
        refreshPicked()
        say(PhasePrismInputMap.chamberReading(chamber, level: level, setting: core.playState.setting))
    }

    /// Chooses packet `packet` for Harmonic − and Harmonic + (a picker button); its harmonic dial then owns the
    /// highlight, and its source's reading is announced (`PhasePrismInputMap.sourceReading`). A packet outside the
    /// shown play, or watching, changes nothing. A one-harmonic packet may be chosen: a refused step is answered with
    /// the game's words.
    ///
    /// Cost: O(|allowed|) plus one reading.
    func pickPacket(_ packet: Int) {
        guard let core = latestCore, core.watchState == nil else { return }
        let level: PhasePrismLevel = core.play.level
        guard packet >= 0, packet < level.packets.count else { return }
        mirror.pickedPacket = packet
        mirror.pickedDial = .harmonic(packet: packet)
        highlightOwner = .picker
        refreshPicked()
        say(PhasePrismInputMap.sourceReading(packet, level: level, setting: core.playState.setting))
    }

    /// Phase − or + (dial `.phase`: `prism.phase [c, direction]` of the chosen chamber) and Harmonic − or +
    /// (dial `.harmonic`: `prism.harmonic [p, direction]` of the chosen packet), `direction` −1 or +1; without a chosen
    /// dial of that kind, "Select a chamber or a source first" (`PhasePrismInputMap.selectDialFirst`). The stepped
    /// dial becomes the highlighted one.
    ///
    /// Cost: O(1) plus the action.
    func stepPicked(dial: StepDial, direction: Int) {
        guard let port else { return }
        switch dial {
        case .phase:
            guard let chamber = mirror.pickedChamber else {
                say(PhasePrismInputMap.selectDialFirst)
                return
            }
            mirror.pickedDial = .chamber(chamber)
            send("prism.phase", [Double(chamber), Double(direction)], port: port)
        case .harmonic:
            guard let packet = mirror.pickedPacket else {
                say(PhasePrismInputMap.selectDialFirst)
                return
            }
            mirror.pickedDial = .harmonic(packet: packet)
            send("prism.harmonic", [Double(packet), Double(direction)], port: port)
        }
    }

    /// Opens level `id` of the level list (`level.open [n]`); nothing without a port or for an id outside the catalog.
    ///
    /// Cost: O(1) plus the action.
    func openLevel(_ id: String) {
        guard let port, let number = Core.levelNumber(of: id) else { return }
        send("level.open", [Double(number)], port: port)
    }

    /// Handles one interaction output from `source`: the source becomes the active one (and owns the highlight) when
    /// it selects or previews a step, a selected dial becomes the pickers' chosen chamber or packet, every action is
    /// sent (`PuzzleMessenger.sendMoves`, Q4), every piece of feedback is shown.
    ///
    /// Cost: O(actions + feedback) plus one snapshot refresh and the rows.
    func deliver(_ output: PrismInteractionOutput, from source: PuzzleInputSource) {
        if output.selection != nil || output.pending != nil {
            activeSource = source
            highlightOwner = .interaction
        }
        if let core = latestCore, core.watchState == nil, case .dial(let variable)? = output.selection {
            let level: PhasePrismLevel = core.play.level
            switch variable {
            case .chamber(let chamber) where chamber >= 0 && chamber < level.chambers.count:
                mirror.pickedChamber = chamber
                mirror.pickedDial = variable
            case .harmonic(let packet) where packet >= 0 && packet < level.packets.count:
                mirror.pickedPacket = packet
                mirror.pickedDial = variable
            default:
                break
            }
        }
        present(output.feedback)
        PuzzleMessenger.sendMoves(
            output.actions, port: self.port, control: { (move: PhasePrismAction) in Self.control(for: move) },
            send: { (control: String, values: [Double], held: ExperienceActionPort) -> ActionResult in
                self.send(control, values, port: held, explainPlayRefusal: false)
            },
            refused: { (result: ActionResult, move: PhasePrismAction) in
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
    private func refreshRows(_ core: PhasePrismExperienceCore) {
        let shown = core.shown
        let rows: PhasePrismRows = Self.rows(level: shown.level, state: shown.state)
        if mirror.chambers != rows.chambers { mirror.chambers = rows.chambers }
        if mirror.packets != rows.packets { mirror.packets = rows.packets }
        if mirror.rings != rows.rings { mirror.rings = rows.rings }
        if mirror.cages != rows.cages { mirror.cages = rows.cages }
        refreshPicked()
    }

    /// The words of a choice: the chosen chamber's and packet's labels joined by ", ", or "Nothing chosen".
    ///
    /// Cost: O(1). Deterministic.
    nonisolated static func pickedText(chamber: Int?, packet: Int?) -> String {
        let parts: [String] = [chamber.map { PhasePrismInputMap.chamberLabel($0) },
                               packet.map { PhasePrismInputMap.sourceLabel($0) }].compactMap { $0 }
        return parts.isEmpty ? nothingChosenText : parts.joined(separator: ", ")
    }

    /// Refreshes the words of the choice (``pickedText(chamber:packet:)``).
    private func refreshPicked() {
        let text: String = Self.pickedText(chamber: mirror.pickedChamber, packet: mirror.pickedPacket)
        if mirror.pickedText != text { mirror.pickedText = text }
    }

    /// The interaction's feedback for a refused play action (`PuzzleCoreParts.refusedCopy`, Q5): the refused play is
    /// copied from the latest core and asked once more, which gives the typed refusal. Nil for a refusal that is not
    /// the play's.
    private func rejection(_ result: ActionResult, move: PhasePrismAction,
                           source: PuzzleInputSource) -> [PrismFeedback]? {
        let interaction: PhasePrismInteraction? = source == .panel ? inputView?.interaction : canvas
        return PuzzleCoreParts.refusedCopy(
            result, core: latestCore,
            apply: { (play: inout PhasePrismPlay) -> Result<PrismPlayState, PrismRejection> in
                play.apply(move)
            },
            answer: { (refused: PrismRejection, core: PhasePrismExperienceCore) -> [PrismFeedback]? in
                interaction?.rejected(refused, action: move, state: core.playState)
            })
    }

    /// Shows the announcements of `feedback` and logs the cue presentations.
    private func present(_ feedback: [PrismFeedback]) {
        let settings: GuideSettings = latestCore?.settings ?? .standard
        for item in feedback {
            switch item {
            case .cue(let cue):
                cues.append(PrismComfortMapping.cue(cue, comfort: comfort(settings)))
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
                                      playText: { (code: String, core: PhasePrismExperienceCore) -> String in
                                          let index: Int? = PuzzleCoreParts.index(values.first)
                                          return Self.playRefusalText(
                                              code, chamber: control == "prism.phase" ? index : nil,
                                              packet: control == "prism.harmonic" ? index : nil,
                                              level: core.play.level, state: core.playState)
                                      })
                              })
    }

    /// The words of a play rule refusal code `r03-g08.<reason>` (`PhasePrismInputMap.refusalText` with the stepped
    /// dial: the ended-level text of the state for `levelEnded`, "Chamber <i + 1> is fixed", "Packet <p + 1> has one
    /// harmonic", the shared no-moves, undo and redo texts; the shared "not possible" text for a reason without words
    /// (`staleTick`), an unknown code or a fixed-chamber or locked-harmonic refusal without its dial); `chamber` is
    /// the chamber of a `prism.phase` step and `packet` the packet of a `prism.harmonic` step, if any (the map drops
    /// one outside the level).
    ///
    /// Cost: O(1). Deterministic.
    static func playRefusalText(_ code: String, chamber: Int?, packet: Int?, level: PhasePrismLevel,
                                state: PrismPlayState) -> String {
        let head: String = PrismCodes.codePrefix + "."
        guard code.hasPrefix(head),
              let reason = PrismRejectReason(rawValue: String(code.dropFirst(head.count))) else {
            return SceneAnnouncements.notPossible
        }
        // The tick is not read by the text table; 0 stands in for it.
        let action: PhasePrismAction?
        if let chamber {
            action = .phase(chamber: chamber, direction: 1, tick: 0)
        } else if let packet {
            action = .harmonic(packet: packet, direction: 1, tick: 0)
        } else {
            action = nil
        }
        return PhasePrismInputMap.refusalText(reason, action: action, level: level, state: state)
            ?? SceneAnnouncements.notPossible
    }

    // MARK: Tutorial and hints

    /// The tutorial's events (`GuideTutorialState.advance`, Q1): an accepted turn completes step 0; a solve of pp-001
    /// step 1; a solve of pp-002 step 2.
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
            say(PrismGuideFeedback.nothingToAcknowledge)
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
                         search: { (play: PhasePrismPlay, ladderLevel: Int) -> String in
                             PrismGuideFeedback.hintSentence(
                                 PrismGuideFeedback.hint(level: play.level, play: play, ladderLevel: ladderLevel))
                         },
                         shown: { [weak self] in
                             guard let self, let core = self.latestCore else { return }
                             self.showGuide(core)
                         })
    }
}

/// The control panel of Phase Prism: the shared `PuzzlePanelScaffold` (status lines, the shared buttons and the
/// hosted views, identifiers "pp.<name>") with one reading per chamber and per packet, the chamber picker (rows of
/// six), the packet picker, Phase −, Phase +, Harmonic −, Harmonic +, one reading per target ring and per trap cage;
/// labelled buttons only (no segmented picker).
struct PhasePrismControls: View {
    /// What the panel shows.
    let mirror: PhasePrismMirror
    /// The guide view.
    let guideView: PhasePrismGuideView
    /// The holder of the input view.
    let inputHost: SingleViewHost
    /// The level list.
    let levelListView: PhasePrismLevelListView
    /// Sends a control with its values through the presenter.
    let sendAction: (String, [Double]) -> Void
    /// Chooses a chamber through the presenter.
    let pickChamber: (Int) -> Void
    /// Chooses a packet through the presenter.
    let pickPacket: (Int) -> Void
    /// Steps the chosen chamber's phase or the chosen packet's harmonic by a direction (−1, +1) through the presenter.
    let stepAction: (PhasePrismPresenter.StepDial, Int) -> Void
    /// Asks the presenter for the next hint.
    let hintAction: () -> Void

    /// The panel. The hosted views carry their own identifiers ("pp.guide", "pp.input.host", "pp.levels").
    ///
    /// Cost: O(chambers + packets + rings + traps).
    var body: some View {
        PuzzlePanelScaffold(mirror: mirror.status, identifier: { PhasePrismPresenter.identifier($0) },
                            hasHint: true, tagsHostedViews: false, levelCount: PhasePrismPresenter.levelCount,
                            send: sendAction, hint: hintAction, guide: HostedUIView(guideView),
                            input: HostedUIView(inputHost), levels: HostedUIView(levelListView)) {
            ForEach(mirror.chambers) { (row: PhasePrismReadingRow) in
                reading(row.label, row.value, "chamber.\(row.id)")
            }
            ForEach(mirror.packets) { (row: PhasePrismReadingRow) in
                reading(row.label, row.value, "packet.\(row.id)")
            }
            ForEach(Self.rowStarts(mirror.chambers.count), id: \.self) { (start: Int) in
                PuzzlePanelRow {
                    ForEach(Self.row(mirror.chambers, from: start)) { (row: PhasePrismReadingRow) in
                        pickerButton(row, chosen: mirror.pickedChamber == row.id, name: "choose-chamber") {
                            pickChamber(row.id)
                        }
                    }
                }
            }
            PuzzlePanelRow {
                ForEach(mirror.packets) { (row: PhasePrismReadingRow) in
                    pickerButton(row, chosen: mirror.pickedPacket == row.id, name: "choose-packet") {
                        pickPacket(row.id)
                    }
                }
            }
            Text(mirror.pickedText)
                .accessibilityIdentifier(PhasePrismPresenter.identifier("picked"))
            PuzzlePanelRow {
                button("Phase back", "phase-minus", title: "Phase \u{2212}") { stepAction(.phase, -1) }
                button("Phase forward", "phase-plus", title: "Phase +") { stepAction(.phase, 1) }
            }
            PuzzlePanelRow {
                button("Harmonic back", "harmonic-minus", title: "Harmonic \u{2212}") { stepAction(.harmonic, -1) }
                button("Harmonic forward", "harmonic-plus", title: "Harmonic +") { stepAction(.harmonic, 1) }
            }
            ForEach(mirror.rings) { (row: PhasePrismReadingRow) in
                reading(row.label, row.value, "ring.\(row.id)")
            }
            ForEach(mirror.cages) { (row: PhasePrismReadingRow) in
                reading(row.label, row.value, "cage.\(row.id)")
            }
        }
    }

    /// The first index of each picker row of `count` buttons, ``PhasePrismPresenter/pickerRowWidth`` per row.
    ///
    /// Cost: O(count ÷ width). Deterministic.
    static func rowStarts(_ count: Int) -> [Int] {
        Array(stride(from: 0, to: max(count, 0), by: PhasePrismPresenter.pickerRowWidth))
    }

    /// The rows of `rows` from index `start`, at most ``PhasePrismPresenter/pickerRowWidth`` of them.
    ///
    /// Cost: O(width). Deterministic.
    static func row(_ rows: [PhasePrismReadingRow], from start: Int) -> [PhasePrismReadingRow] {
        let end: Int = min(start + PhasePrismPresenter.pickerRowWidth, rows.count)
        return start < end ? Array(rows[start..<end]) : []
    }

    /// A picker button of `row`: identifier "pp.<name>.<id>", label "Choose <label>" ("<label>, chosen" once
    /// chosen), title "<label>" ("✓" appended once chosen).
    private func pickerButton(_ row: PhasePrismReadingRow, chosen: Bool, name: String,
                              action: @escaping () -> Void) -> some View {
        let title: String = row.label + (chosen ? " \u{2713}" : "")
        return button(chosen ? "\(row.label), chosen" : "Choose \(row.label)", "\(name).\(row.id)", title: title,
                      action: action)
    }

    /// A reading element: the visible "label: value" with the VoiceOver label and value, identifier "pp.<name>".
    private func reading(_ label: String, _ value: String, _ name: String) -> some View {
        Text("\(label): \(value)")
            .accessibilityLabel(label)
            .accessibilityValue(value)
            .accessibilityIdentifier(PhasePrismPresenter.identifier(name))
    }

    /// The shared `PuzzlePanelButton` with accessibility label `label`, identifier "pp.<name>" and visible `title`
    /// (the label when nil).
    private func button(_ label: String, _ name: String, title: String? = nil,
                        action: @escaping () -> Void) -> some View {
        PuzzlePanelButton(label, identifier: PhasePrismPresenter.identifier(name), title: title, action: action)
    }
}
#endif
