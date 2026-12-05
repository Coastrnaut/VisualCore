// HarmonicArchipelagoPresenter — feature R03-G04-10 (T-R03G0410-012, FR-R03G0410-002, 004, research R7; plan
// "Architecture and flow"; contract specs/r03-g04-10-implementation-lock-and-device-read/contracts/api.md). The
// adapter of Harmonic Archipelago to the shared experience host, on the pattern of Prism Symphony's presenter
// (R03-G03-10) but written on the shared presenter pieces lifted at plan (L4 … L10): `TierSnapshotCache`,
// `PuzzleCoreParts`, `PuzzleInputSource`, `PuzzleHintKey`, `PuzzleSummaryText`, `WarmProgramSet`, `LitEffectSlot`,
// `PuzzleStatusMirror` and `PuzzlePanelScaffold`. It adds no rule, look or shader: it routes the R03-G04-04 … 09
// pieces.
// R03-G04-10 (T-R03G0410-031…033): adopts PuzzleHintSearch, PuzzleMessenger and GuideAcknowledgement.
//
// Drawing: the shown play is the open level's play, or the watched copy while watching. The presenter keeps an
// `ArchipelagoSceneSnapshot` of the shown level at the preview settings of the active interaction (the island settings
// with the pending count applied), membrane tick 0 and tier `core.qualityTier`, in a `TierSnapshotCache` whose key is
// the level and the island settings (the selection is a uniform, so a key that differs only in the selection compiles
// nothing); one snapshot is kept per tier and the scene cache is made again when the shown level changes. That
// snapshot feeds the picking of both interactions and the panel's input view. The frame is drawn by
// `HarmonicArchipelagoLitDrawing` inside the shared `EffectScene` (`effectScene(level:settings:look:reduceFlashing:)`)
// held by a `LitEffectSlot` (`requiresLitFrame` true, as Prism): the lit drawing owns its own scene cache and colours
// the membranes per beat tick, so a changed setting is handed over with `update(settings:)` (only changed parts are
// rebuilt), a changed tier with `apply(_:reduceFlashing:to:)` (uniforms and the glow graph), and a changed level makes
// a new effect scene (the drawing is bound to one level). The camera is the canvas interaction's bounded orbit; the
// selected island or bridge is highlighted (`ArchipelagoInputSettings.standard.highlightGain`); the clues follow
// `GuideComfort` (`setClues(level:on:)`, set again only when the switch flips); the beat is the frame index, held at 0
// under Reduce Motion (`ArchipelagoComfortMapping.beat` and `setReduceMotion`); a solve celebrates through the shared
// `GuideCelebrationClock`.
//
// Lifecycle: `setup` compiles the four lit programs (island, stone, storm, membrane in
// `HarmonicArchipelagoShaders.classOrder`) through the registry's program cache with a `WarmProgramSet`, so the first
// frame finds them cached, and sets the effect scene up again (or makes it, when a snapshot is already known: the
// shell describes the prepared core before the host exists). A lit program that fails is the lit drawing's own
// fail-closed fallback: it hands drawing to `HarmonicArchipelagoGeometryDrawing` (the unlit R03-G04-04 picture) and no
// probe is declared then; the guide notes it while clues are on (`ArchipelagoComfortMapping.notice`). `teardown`
// tears the effect scene down (every buffer, program and target, the fallback's too), releases the warmed programs and
// drops the drawing; the next `setup` or frame builds it again. `shedCaches` (the memory warning) releases the
// drawing's GPU objects (rebuilt from its CPU state on the next frame), drops the kept snapshots of every other tier
// and the scene cache. A scene compile error propagates from `draw` (the shell's failure view).
//
// Input: canvas touches go to the presenter's `HarmonicArchipelagoInteraction` (a value, held as a `var`; picking with
// the kept snapshot and the view size); the panel holds `HarmonicArchipelagoInputView` (hardware keys, VoiceOver and
// Switch Control islands and bridges) in a shared `SingleViewHost` ("ha.input.host"), with its own interaction of the
// same level. Every action either produces is sent through the `ExperienceActionPort` (the engine supplies the tick); a
// rule refusal of a play action is turned into feedback by `HarmonicArchipelagoInteraction.rejected(_:action:state:)`
// with the refusal of a copy of the refused play, other refusals into words. The latest source to select or preview
// owns the highlight and the preview; its pending count clears the other's. Both interactions are made again when the
// shown level changes. The panel is the shared `PuzzlePanelScaffold` (identifiers "ha.…": level, moves, status, the
// shared Undo, Redo, Restart, Check ("ha.commit"), Hint, level, watching and settings buttons) with Archipelago's
// rows: per island its readings ("ha.island.i.mode", "ha.island.i.phase", or "ha.island.i" when fixed in both) and,
// for an adjustable island, mode − and + ("ha.island.i.mode.minus", "….mode.plus": select the island and send
// `island.tuneMode [i, ∓1]`), phase − and + ("ha.island.i.phase.minus", "….phase.plus": `island.tunePhase [i, ∓1]`)
// and Select ("ha.island.i.select"); per bridge its reading ("ha.bridge.b"). Then the guide view ("ha.guide", feedback
// sentence first, the clue-fallback note), the input host and the level list ("ha.levels"). Hints are the core's
// ladder (`hint.next`); the hint sentence of the ladder's level is searched off the main actor.
//
// Words: the summary (`PuzzleSummaryText`, prefix "Harmonic Archipelago.") and the panel rows reuse the VoiceOver texts
// of `HarmonicArchipelagoInputMap.controls` (R03-G04-06 and 07): each island reads its mode and phase with the state
// of every bridge on it, each bridge its two islands and whether it holds; then the moves, the outcome and
// `ArchipelagoGuideFeedback.sentence`.
//
// Probes (FR-R03G0410-004): `HarmonicArchipelagoFrameProbes.frameProbes` of the Scene target (backdrop-top-left and
// backdrop-bottom-left, `dark`): the lit drawing clears black at every tier. None before a frame of the lit drawing
// has been drawn or while it falls back (`LitEffectSlot.probesAllowed`). `probeValues(_:)` gives the core's state for
// tests as the pairs `level` → "ha-001", `solved` → "false".
//
// No purchase, store, network or clock-driven rule: only presentation reads the event clock (the gesture timeouts).
#if os(iOS)
import Foundation
import HarmonicArchipelagoCore
import HarmonicArchipelagoScene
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

/// One spoken reading of the panel: a control's VoiceOver label and value (`HarmonicArchipelagoInputMap.controls`).
struct HarmonicArchipelagoReading: Equatable {
    /// The spoken label, for example "Island 1 mode".
    let label: String
    /// The VoiceOver value, for example "mode 1, place 1 of 3; bridges: 1 unsafe, misses stone 1".
    let value: String
}

/// One island row of the panel: the island's index, its label and its mode, phase or fixed reading.
struct HarmonicArchipelagoIslandRow: Equatable, Identifiable {
    /// The island index, 0 … islands − 1.
    let id: Int
    /// The spoken name, for example "Island 1".
    let label: String
    /// The adjustable mode control's reading, nil when the island has one mode.
    var mode: HarmonicArchipelagoReading?
    /// The adjustable phase control's reading, nil when the island has one step.
    var phase: HarmonicArchipelagoReading?
    /// The reading of an island fixed in both, nil for an adjustable island.
    var fixed: HarmonicArchipelagoReading?

    /// Whether the island has at least one adjustable control (its row then has tune and Select buttons).
    var adjustable: Bool { mode != nil || phase != nil }
}

/// One bridge row of the panel: the bridge's index and its reading.
struct HarmonicArchipelagoBridgeRow: Equatable, Identifiable {
    /// The bridge index, 0 … bridges − 1.
    let id: Int
    /// The bridge's reading, for example "Bridge 1, island 1 to island 2" and "holds".
    let reading: HarmonicArchipelagoReading
}

/// What the controls show: the shared status lines plus Archipelago's island and bridge rows.
@MainActor
@Observable
final class HarmonicArchipelagoMirror {
    /// The shared status the panel scaffold reads (level, moves, status, message, watching, settings, summary).
    let status: PuzzleStatusMirror = PuzzleStatusMirror()
    /// The island rows of the shown level, in level order.
    var islands: [HarmonicArchipelagoIslandRow] = []
    /// The bridge rows of the shown level, in level order.
    var bridges: [HarmonicArchipelagoBridgeRow] = []
    /// The selected island, nil without one.
    var selectedIsland: Int?
    /// The selected bridge, nil without one.
    var selectedBridge: Int?
}

/// The part of a drawn scene that decides its meshes: the shown level and the shown island settings.
struct HarmonicArchipelagoMeshKey: Hashable {
    /// The level id.
    let levelID: String
    /// The island settings drawn (one mode index and one phase step per island).
    let settings: ArchipelagoSettings
}

/// The key of a drawn scene: the shown level, the shown island settings, the selection and the tier.
struct HarmonicArchipelagoSnapshotKey: Equatable {
    /// The level id.
    let levelID: String
    /// The island settings drawn.
    let settings: ArchipelagoSettings
    /// The selection highlighted (a uniform only), nil without one.
    let selection: ArchipelagoSelection?
    /// The quality tier, 0 … 3.
    let tier: Int

    /// The key without the selection and the tier: the part that decides the meshes of one tier.
    var meshKey: HarmonicArchipelagoMeshKey {
        HarmonicArchipelagoMeshKey(levelID: levelID, settings: settings)
    }
}

extension HarmonicArchipelagoLitDrawing: LitFallbackReporting {}

/// The presenter of Harmonic Archipelago (see the file header): the lit drawing with its unlit fallback, the input
/// view, the guide and the level list over a `HarmonicArchipelagoExperienceCore`.
@MainActor
public final class HarmonicArchipelagoPresenter: ExperiencePresenter {
    /// The pure core this presenter draws.
    public typealias Core = HarmonicArchipelagoExperienceCore

    /// The most cue presentations kept in ``cueLog``.
    static let cueLogLimit: Int = 64
    /// The level count, 100.
    nonisolated static let levelCount: Int = HarmonicArchipelagoExperienceCore.levelNumbers.upperBound
    /// The prefix of every panel identifier: "ha." (the guide's "ha.guide…" and the list's "ha.levels…" share it).
    nonisolated static let identifierPrefix: String = "ha."
    /// The identifier of the input view's holder.
    static let inputHostIdentifier: String = "ha.input.host"

    /// Whether Reduce Motion is on.
    let reduceMotion: Bool
    /// Whether Reduce Flashing is on.
    let reduceFlashing: Bool
    /// What the controls show.
    let mirror: HarmonicArchipelagoMirror = HarmonicArchipelagoMirror()
    /// The guide panel (tutorial, idea card, feedback, note; "ha.guide").
    let guideView: HarmonicArchipelagoGuideView = HarmonicArchipelagoGuideView()
    /// The level list ("ha.levels").
    let levelListView: HarmonicArchipelagoLevelListView =
        HarmonicArchipelagoLevelListView(list: ArchipelagoLevelList(progress: .fresh), progress: .fresh)
    /// The holder of the panel's input view ("ha.input.host"), swapped per level; the old view's gesture is cancelled.
    let inputHost: SingleViewHost = SingleViewHost(identifier: HarmonicArchipelagoPresenter.inputHostIdentifier)
    /// The effect scene around the lit drawing with what it was drawn with (shared, L8).
    let slot: LitEffectSlot<EffectScene, HarmonicArchipelagoLitDrawing, HarmonicArchipelagoSnapshotKey> =
        LitEffectSlot(requiresLitFrame: true, lit: { (scene: EffectScene) -> HarmonicArchipelagoLitDrawing? in
            HarmonicArchipelagoLitDrawing.litDrawing(of: scene)
        })
    /// The system flags read for the clues (tests replace it).
    var systemFlags: @MainActor () -> GuideSystemFlags = {
        GuideSystemFlags(differentiateWithoutColor: UIAccessibility.shouldDifferentiateWithoutColor)
    }
    /// The event clock of the gesture timeouts, the `UITouch.timestamp` clock (tests replace it).
    var eventClock: @MainActor () -> Double = { ProcessInfo.processInfo.systemUptime }

    /// The canvas interaction of the shown level (a value, mutated in place); nil before the first core.
    private(set) var canvas: HarmonicArchipelagoInteraction?
    /// The level id the interactions belong to.
    private(set) var interactionLevelID: String?
    /// The source that last selected or previewed.
    private(set) var activeSource: PuzzleInputSource = .canvas
    /// The latest core seen.
    private(set) var latestCore: HarmonicArchipelagoExperienceCore?
    /// The last canvas size in points (the aspect a new canvas interaction is framed for); nil before a touch.
    private var canvasSize: Vec2?
    /// The kept snapshot per tier, keyed by level and island settings (shared, L4).
    private var scenes: TierSnapshotCache<HarmonicArchipelagoMeshKey, ArchipelagoSceneSnapshot> = TierSnapshotCache()
    /// The scene cache of ``cacheLevelID``; nil before the first compile and after `shedCaches`.
    private var sceneCache: ArchipelagoSceneCache?
    /// The level the scene cache belongs to.
    private var cacheLevelID: String?
    /// The snapshot shown now (picking and the input view).
    private(set) var currentSnapshot: ArchipelagoSceneSnapshot?
    /// The level of ``currentSnapshot``.
    private(set) var currentLevel: HarmonicArchipelagoLevel?
    /// The settings of ``currentSnapshot`` (the preview settings).
    private(set) var currentSettings: ArchipelagoSettings?
    /// The key of ``currentSnapshot`` with the shown selection.
    private(set) var currentKey: HarmonicArchipelagoSnapshotKey?
    /// The level the effect scene's lit drawing was made for.
    private var drawnLevelID: String?
    /// The clue switch the lit drawing holds; nil until set on the current effect scene.
    private var drawnCluesOn: Bool?
    /// The programs compiled in `setup`, released in `teardown` (shared, L7).
    private var warm: WarmProgramSet = WarmProgramSet()
    /// The port of the controls (set by `makeControls`, `send` and `pointer`).
    private weak var port: ExperienceActionPort?
    /// The tutorial step shown (0 tune, 1 check, 2 back, 3 free, 4 done).
    private(set) var tutorialStep: Int = 0
    /// Levels whose idea card was acknowledged.
    private var dismissedCards: Set<String> = []
    /// The message line and the way the controls send actions (shared `PuzzleMessenger`, T-R03G0410-032): mirrors a
    /// message in the panel status, refreshes the guide from the latest core and announces through the guide view.
    private lazy var messenger: PuzzleMessenger = PuzzleMessenger(
        mirror: { [weak self] (text: String?) in self?.mirror.status.message = text },
        refresh: { [weak self] in
            guard let self, let core = self.latestCore else { return }
            self.showGuide(core)
        },
        announce: { [weak self] (text: String) in self?.guideView.announce(text) })
    /// The hint sentence shown and its search off the main actor (shared `PuzzleHintSearch`, T-R03G0410-031).
    private let hint: PuzzleHintSearch<PuzzleHintKey> = PuzzleHintSearch()
    /// The last refusal or announcement, shown until the next accepted action.
    var message: String? { messenger.message }
    /// The hint sentence shown, nil without one.
    var hintText: String? { hint.text }
    /// The solve celebration's clock (the shared `GuideCelebrationClock`).
    private var celebration: GuideCelebrationClock = GuideCelebrationClock()
    /// The celebration factor of the last frame (tests).
    private(set) var lastCelebration: Double = 1
    /// The presentations of the refusal cues, oldest first, at most ``cueLogLimit`` (tests and diagnostics).
    private(set) var cueLog: [GuideCuePresentation] = []
    /// The progress the level list shows.
    private var listedProgress: ArchipelagoProgress = .fresh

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
    static func shown(_ core: HarmonicArchipelagoExperienceCore)
        -> (level: HarmonicArchipelagoLevel, state: HarmonicArchipelagoState, watching: Bool) {
        if let watching = core.watchState { return (watching.play.level, watching.play.state, true) }
        return (core.play.level, core.playState, false)
    }

    /// The level number of a catalog id "ha-NNN", or nil.
    static func levelNumber(_ id: String) -> Int? {
        ArchipelagoProgress.number(of: id)
    }

    /// The catalog id of level `number`: "ha-" and three digits.
    static func levelID(_ number: Int) -> String {
        ArchipelagoProgress.id(of: number)
    }

    /// The tier drawn: the core's, clamped to the look table.
    static func drawTier(_ core: HarmonicArchipelagoExperienceCore) -> Int {
        min(max(core.qualityTier, 0), ArchipelagoLookTable.standard.tiers.count - 1)
    }

    /// Whether `status` is solved.
    static func isSolved(_ status: ArchipelagoStatus) -> Bool {
        if case .solved = status { return true }
        return false
    }

    /// The core's state for tests: `level` → the open level id, `solved` → "true" while the open play is solved.
    static func probeValues(_ core: HarmonicArchipelagoExperienceCore) -> [String: String] {
        PuzzleCoreParts.probeValues(levelID: core.levelID, solved: isSolved(core.playState.status))
    }

    /// The control and values of a play action of an interaction (the engine supplies the tick).
    static func control(for move: HarmonicArchipelagoAction) -> (control: String, values: [Double]) {
        switch move {
        case .tuneMode(let island, let by, _): ("island.tuneMode", [Double(island), Double(by)])
        case .tunePhase(let island, let by, _): ("island.tunePhase", [Double(island), Double(by)])
        case .setMode(let island, let index, _): ("island.setMode", [Double(island), Double(index)])
        case .setPhase(let island, let step, _): ("island.setPhase", [Double(island), Double(step)])
        case .undo: ("play.undo", [])
        case .redo: ("play.redo", [])
        case .restart: ("play.restart", [])
        case .commit: ("play.commit", [])
        }
    }

    /// The panel identifier of element `name`: "ha." and the name.
    nonisolated static func identifier(_ name: String) -> String {
        identifierPrefix + name
    }

    /// The four lit programs in draw order (`HarmonicArchipelagoShaders.classOrder`), named by part class, for the
    /// shared `WarmProgramSet`.
    static func programSources() -> [(name: String, source: () throws -> LitProgramSource)] {
        HarmonicArchipelagoShaders.classOrder.map { (classIndex: Int) in
            let name: String = ArchipelagoPartClass(rawValue: classIndex).map { "\($0)" } ?? "class \(classIndex)"
            return (name: name, source: { HarmonicArchipelagoShaders.programSource(classIndex: classIndex) })
        }
    }

    // MARK: Scene

    /// The snapshot of `level` at `settings` and `tier` (membrane tick 0): the kept one of that tier when its key
    /// matches, else a cache snapshot (the cache is made again for another level).
    private func compiled(_ level: HarmonicArchipelagoLevel, settings: ArchipelagoSettings,
                          tier: Int) throws -> ArchipelagoSceneSnapshot {
        let key: HarmonicArchipelagoMeshKey = HarmonicArchipelagoMeshKey(levelID: level.id, settings: settings)
        return try scenes.value(key: key, tier: tier) {
            var cache: ArchipelagoSceneCache = (cacheLevelID == level.id ? sceneCache : nil)
                ?? ArchipelagoSceneCache(level: level)
            // Released while the local copy mutates, so the cache's dictionaries are not copied.
            sceneCache = nil
            defer {
                sceneCache = cache
                cacheLevelID = level.id
            }
            return try cache.snapshot(settings: settings, tick: 0, tier: tier)
        }
    }

    /// Scene compilations since creation (tests: a frame without a change compiles nothing).
    var compileCount: Int { scenes.compileCount }

    /// The panel's input view shown, nil before the first level.
    private var inputView: HarmonicArchipelagoInputView? { inputHost.shown as? HarmonicArchipelagoInputView }

    /// The interaction that last selected or previewed: the panel's input view's or the canvas'.
    private var activeInteraction: HarmonicArchipelagoInteraction? {
        if activeSource == .panel, let interaction = inputView?.interaction { return interaction }
        return canvas
    }

    /// The selection shown: the active interaction's, nil while watching.
    private func shownSelection(watching: Bool) -> ArchipelagoSelection? {
        watching ? nil : activeInteraction?.selection
    }

    /// The aspect a new canvas interaction is framed for: the last canvas size's, else 1.
    private var canvasAspect: Double {
        guard let size = canvasSize, size.x > 0, size.y > 0, size.x.isFinite, size.y.isFinite else { return 1 }
        return size.x / size.y
    }

    /// Brings the interactions, the shown snapshot and the input view in line with `core`: new interactions when the
    /// shown level changed, then the snapshot at the preview settings (compiled only when its mesh key changed).
    @discardableResult
    private func refreshScene(_ core: HarmonicArchipelagoExperienceCore) throws -> ArchipelagoSceneSnapshot {
        let shown = Self.shown(core)
        let tier: Int = Self.drawTier(core)
        if interactionLevelID != shown.level.id || canvas == nil {
            let base: ArchipelagoSceneSnapshot = try compiled(shown.level, settings: shown.state.settings, tier: tier)
            canvas = HarmonicArchipelagoInteraction(level: shown.level, snapshot: base, aspect: canvasAspect)
            // Set before the swap, so nothing the old view still delivers makes the interactions again.
            interactionLevelID = shown.level.id
            let view: HarmonicArchipelagoInputView = HarmonicArchipelagoInputView()
            view.onOutput = { [weak self] (output: ArchipelagoInteractionOutput) in
                self?.deliver(output, from: .panel)
            }
            inputHost.install(view, cancel: { (old: UIView) in
                guard let old = old as? HarmonicArchipelagoInputView else { return }
                // The old view's cancel belongs to the level left: it is not delivered.
                old.onOutput = nil
                old.cancelGesture()
            })
            activeSource = .canvas
            slot.drawnOrbit = nil
        }
        let settings: ArchipelagoSettings = shown.watching ? shown.state.settings
            : (activeInteraction?.previewSettings(shown.state) ?? shown.state.settings)
        let snapshot: ArchipelagoSceneSnapshot = try compiled(shown.level, settings: settings, tier: tier)
        currentSnapshot = snapshot
        currentLevel = shown.level
        currentSettings = settings
        currentKey = HarmonicArchipelagoSnapshotKey(levelID: shown.level.id, settings: settings,
                                                    selection: shownSelection(watching: shown.watching), tier: tier)
        inputView?.update(level: shown.level, snapshot: snapshot, state: shown.state, tick: shown.state.lastTick)
        return snapshot
    }

    /// The comfort settings of `settings` under this presenter's switches and the system flags.
    private func comfort(_ settings: GuideSettings) -> GuideComfort {
        GuideComfort(settings: settings, reduceMotion: reduceMotion, reduceFlashing: reduceFlashing,
                     system: systemFlags())
    }

    // MARK: ExperiencePresenter: GPU

    /// Compiles the four lit programs through the registry's cache and sets the effect scene up again, or makes it
    /// when a snapshot is already known. A program that fails is recorded in ``warmFailure``; the lit drawing then
    /// takes its unlit fallback on the first frame.
    public func setup(_ context: RenderContext) throws {
        warm.warm(Self.programSources(), registry: context.resources)
        if try !slot.setUpAgain(context), let level = currentLevel, let settings = currentSettings,
           let core = latestCore {
            _ = try makeEffect(level: level, settings: settings, tier: Self.drawTier(core), context: context)
        }
    }

    /// Why warming a program failed (the first failure, by part class), if it did.
    var warmFailure: String? { warm.failure }

    /// Follows the new drawable size.
    public func resize(_ context: RenderContext) {
        slot.resize(context)
    }

    /// The effect scene around a new lit drawing of `level` at `settings` and `tier`'s look, set up on `context`.
    private func makeEffect(level: HarmonicArchipelagoLevel, settings: ArchipelagoSettings, tier: Int,
                            context: RenderContext) throws -> EffectScene {
        let look: ArchipelagoLook = ArchipelagoLookTable.standard.tiers[tier]
        let made: EffectScene = try slot.install(key: currentKey, tier: tier, context: context) {
            HarmonicArchipelagoLitDrawing.effectScene(level: level, settings: settings, look: look,
                                                      reduceFlashing: reduceFlashing)
        }
        drawnLevelID = level.id
        drawnCluesOn = nil
        return made
    }

    /// The effect scene around the lit drawing, nil before setup and after teardown.
    var effect: EffectScene? { slot.effect }

    /// The lit drawing inside the effect scene, nil without one.
    var drawing: HarmonicArchipelagoLitDrawing? { slot.drawing }

    /// Whether a frame of the lit drawing (not its fallback) has been drawn since the effect scene was made.
    var litFrameDrawn: Bool { slot.litFrameDrawn }

    /// Draws the shown play of `core` at the core's tier (see the file header).
    public func draw(_ core: HarmonicArchipelagoExperienceCore, tier: Int, context: RenderContext,
                     frame: FrameInfo) throws {
        follow(core)
        try refreshScene(core)
        let drawTier: Int = Self.drawTier(core)
        let shown = Self.shown(core)
        let settings: ArchipelagoSettings = currentSettings ?? shown.state.settings
        if slot.effect != nil, drawnLevelID != shown.level.id {
            // The lit drawing is bound to one level: another level gets a new effect scene.
            slot.teardown(context)
            drawnLevelID = nil
            drawnCluesOn = nil
        }
        let scene: EffectScene = try slot.effect ?? makeEffect(level: shown.level, settings: settings,
                                                               tier: drawTier, context: context)
        guard let lit = slot.drawing else { return }
        if slot.drawnKey?.meshKey != currentKey?.meshKey {
            lit.update(settings: settings)
        }
        slot.drawnKey = currentKey
        if slot.drawnTier != drawTier {
            HarmonicArchipelagoLitDrawing.apply(ArchipelagoLookTable.standard.tiers[drawTier],
                                                reduceFlashing: reduceFlashing, to: scene)
            slot.drawnTier = drawTier
        }
        if let canvas, slot.drawnOrbit != canvas.orbit {
            lit.camera = canvas.camera
            slot.drawnOrbit = canvas.orbit
        }
        let guide: GuideComfort = comfort(core.settings)
        lit.setReduceMotion(guide.reduceMotion)
        lit.setSelection(shownSelection(watching: shown.watching),
                         gain: ArchipelagoInputSettings.standard.highlightGain)
        if drawnCluesOn != guide.clues {
            lit.setClues(level: shown.level, on: guide.clues)
            drawnCluesOn = guide.clues
        }
        lit.setBeat(ArchipelagoComfortMapping.beat(frame.index, comfort: guide))
        lastCelebration = celebrationFactor(shown.state, time: frame.time)
        lit.setCelebration(factor: lastCelebration)
        advanceGestureClocks()
        let fellBack: Bool = lit.fallbackReason != nil
        try scene.render(context, frame: frame)
        slot.noteRendered(lit)
        if fellBack != (lit.fallbackReason != nil) { showGuide(core) }
    }

    /// The celebration glow of `state` at frame time `time`: 1 unless solved; from the first frame that shows a solve,
    /// the shared `GuideCelebrationClock` (the reduced ramp under Reduce Motion or Reduce Flashing).
    private func celebrationFactor(_ state: HarmonicArchipelagoState, time: Double) -> Double {
        celebration.factor(solved: Self.isSolved(state.status), fingerprint: state.fingerprint, time: time,
                           reduced: reduceMotion || reduceFlashing)
    }

    /// Advances both interactions' gesture timeouts to the event clock; a canvas output is delivered when it carries
    /// anything or changed the selection or the pending count.
    private func advanceGestureClocks() {
        let now: Double = eventClock()
        guard now.isFinite else { return }
        inputView?.time(now: now)
        guard let before = canvas, let output = canvas?.time(now: now) else { return }
        if !Self.isQuiet(output) || output.selection != before.selection || output.pending != before.pending {
            deliver(output, from: .canvas)
        }
    }

    /// Tears the effect scene and the lit drawing down (every buffer, program and target, the unlit fallback's too),
    /// releases the warmed programs and drops the drawing.
    public func teardown(_ context: RenderContext) {
        slot.teardown(context)
        drawnLevelID = nil
        drawnCluesOn = nil
        warm.release(context.resources)
    }

    /// Releases the drawing's GPU objects (rebuilt from its CPU state on the next frame), drops the kept snapshots of
    /// every tier but the shown one and the scene cache (made again at the next compile). Run on the memory warning.
    public func shedCaches() {
        slot.shed()
        scenes.keepOnly(tier: currentKey?.tier)
        sceneCache = nil
        cacheLevelID = nil
    }

    /// The probes of a drawn frame: `HarmonicArchipelagoFrameProbes.frameProbes` (the two left backdrop corners,
    /// `dark`: the lit drawing clears black at every tier); none before a frame of the lit drawing has been drawn or
    /// while it falls back to the unlit picture. They do not depend on pixels read back or on the core.
    public func probes(_ core: HarmonicArchipelagoExperienceCore) -> [FrameProbe] {
        guard slot.probesAllowed else { return [] }
        return HarmonicArchipelagoFrameProbes.frameProbes
    }

    // MARK: State in words

    /// Takes `core` in: the level list, the tutorial step and the hint follow it.
    private func follow(_ core: HarmonicArchipelagoExperienceCore) {
        latestCore = core
        tutorialStep = max(tutorialStep, core.progress.tutorialStep)
        if listedProgress != core.progress {
            listedProgress = core.progress
            levelListView.update(ArchipelagoLevelList(progress: core.progress), progress: core.progress)
        }
        hint.follow(current: Self.currentHintKey(core))
    }

    /// The play and ladder level the hint of `core` belongs to (nil while watching or at ladder level 0).
    private static func currentHintKey(_ core: HarmonicArchipelagoExperienceCore) -> PuzzleHintKey? {
        guard core.watchState == nil, core.hintLevel > 0 else { return nil }
        return PuzzleHintKey(fingerprint: core.playState.fingerprint, level: core.hintLevel)
    }

    /// The VoiceOver controls of the shown play (`HarmonicArchipelagoInputMap.controls`: every island's controls,
    /// then every bridge), with the active interaction's pending count.
    private func controls(_ core: HarmonicArchipelagoExperienceCore) -> [ObjectControl] {
        let shown = Self.shown(core)
        let pending: ArchipelagoPendingStep? = shown.watching ? nil : activeInteraction?.pending
        return HarmonicArchipelagoInputMap.controls(level: shown.level, state: shown.state, pending: pending)
    }

    /// The island and bridge rows of `controls` for `level`: mode controls (id i), phase controls (id 400 + i) and
    /// fixed islands (static id i) fill the island rows; bridge elements (id 100 + b) the bridge rows.
    static func rows(_ controls: [ObjectControl], level: HarmonicArchipelagoLevel)
        -> (islands: [HarmonicArchipelagoIslandRow], bridges: [HarmonicArchipelagoBridgeRow]) {
        var islands: [HarmonicArchipelagoIslandRow] = level.islands.indices.map { (index: Int) in
            HarmonicArchipelagoIslandRow(id: index, label: "Island \(index + 1)")
        }
        var bridges: [HarmonicArchipelagoBridgeRow] = []
        let phaseBase: Int = HarmonicArchipelagoPicking.phaseElementBase
        let bridgeBase: Int = HarmonicArchipelagoPicking.bridgeBase
        for control in controls {
            let reading: HarmonicArchipelagoReading = HarmonicArchipelagoReading(label: control.label,
                                                                                 value: control.value)
            let id: Int = control.id
            if id >= 0, id < islands.count {
                if control.kind == .adjustable { islands[id].mode = reading } else { islands[id].fixed = reading }
            } else if id >= phaseBase, id - phaseBase < islands.count {
                islands[id - phaseBase].phase = reading
            } else if id >= bridgeBase, id - bridgeBase < level.bridges.count {
                bridges.append(HarmonicArchipelagoBridgeRow(id: id - bridgeBase, reading: reading))
            }
        }
        return (islands, bridges)
    }

    /// The state in words (`PuzzleSummaryText`, prefix "Harmonic Archipelago."): the level, watching, every island's
    /// and bridge's VoiceOver reading (each island names its mode, phase and the state of its bridges, each bridge its
    /// two islands and whether it holds), the moves, the outcome and the status sentence, then the tutorial
    /// instruction, the hint and the last message. Also refreshes the panel and the guide.
    public func describe(_ core: HarmonicArchipelagoExperienceCore) -> String {
        follow(core)
        _ = try? refreshScene(core)
        let shown = Self.shown(core)
        let number: Int = Self.levelNumber(core.levelID) ?? 0
        let listed: [ObjectControl] = controls(core)
        let sentence: String? = ArchipelagoGuideFeedback.sentence(for: shown.state.status, level: shown.level,
                                                                  settings: shown.state.settings)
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
        refreshRows(core, controls: listed)
        let instruction: String? = ArchipelagoTutorial.instruction(
            progress: ArchipelagoTutorial.restore(step: tutorialStep), levelID: core.levelID,
            enabled: core.settings.tutorial)
        let watch: (level: String, step: String)? = core.watchState.flatMap { (watching: ArchipelagoWatching) in
            core.watchText.map { (text: String) in (level: watching.level, step: text) }
        }
        let text: String = PuzzleSummaryText.compose(
            prefix: "Harmonic Archipelago.", levelNumber: number, levelCount: Self.levelCount,
            levelID: core.levelID, watch: watch,
            readings: listed.map { (control: ObjectControl) in (label: control.label, value: control.value) },
            moves: shown.state.movesSpent, budget: shown.level.budget,
            outcome: PuzzleCoreParts.outcomeText(core.outcome), sentence: sentence, tutorial: instruction,
            hint: hintText, message: message)
        status.summary = text
        showGuide(core)
        return text
    }

    /// Shows the guide: the feedback (the last message, the hint, the watching text or the status sentence), over
    /// the idea card and the tutorial instruction, and the clue-fallback note.
    private func showGuide(_ core: HarmonicArchipelagoExperienceCore) {
        let enabled: Bool = core.settings.tutorial
        let instruction: String? = ArchipelagoTutorial.instruction(
            progress: ArchipelagoTutorial.restore(step: tutorialStep), levelID: core.levelID, enabled: enabled)
        var card: String?
        if !dismissedCards.contains(core.levelID) {
            card = ArchipelagoTutorial.ideaCard(levelID: core.levelID, progress: core.progress, enabled: enabled)
        }
        let shown = Self.shown(core)
        let status: String? = ArchipelagoGuideFeedback.sentence(for: shown.state.status, level: shown.level,
                                                                settings: shown.state.settings)
        let feedback: String? = message ?? hintText ?? core.watchText ?? status
        guideView.hintLevel = core.hintLevel
        guideView.note = ArchipelagoComfortMapping.notice(comfort: comfort(core.settings),
                                                          fallbackActive: drawing?.fallbackReason != nil)
        guideView.show(instruction: instruction, card: card, feedback: feedback)
    }

    // MARK: Controls

    /// The panel: the shared scaffold (status lines and buttons, sent through ``send(_:_:port:explainPlayRefusal:)``)
    /// with the island and bridge rows, the guide, the input view and the level list, each UIKit view wrapped with
    /// the shared `HostedUIView`.
    public func makeControls(_ port: ExperienceActionPort) -> AnyView {
        self.port = port
        return AnyView(HarmonicArchipelagoControls(
            mirror: mirror, guideView: guideView, inputHost: inputHost, levelListView: levelListView,
            sendAction: { [weak self] (control: String, values: [Double]) in self?.send(control, values, port: port) },
            selectAction: { [weak self] (island: Int) in self?.selectIsland(island) },
            hintAction: { [weak self] in self?.requestHint() }))
    }

    /// Canvas gestures tune and set island modes and phases.
    public var gestureActions: Set<String> {
        ["island.tuneMode", "island.tunePhase", "island.setMode", "island.setPhase"]
    }

    /// The native controls send every declared control.
    public var nativeActions: Set<String> { Set(Core.actionIDs) }

    /// Routes a canvas touch through the canvas interaction with the shown snapshot and the view size in points.
    /// Nothing happens before the first core.
    public func pointer(_ event: PointerEvent, viewSize: Vec2, port: ExperienceActionPort) {
        self.port = port
        canvasSize = viewSize
        guard let core = latestCore, let snapshot = currentSnapshot else { return }
        let state: HarmonicArchipelagoState = Self.shown(core).state
        guard let output = canvas?.handle(event, viewport: viewSize, snapshot: snapshot, state: state,
                                          tick: state.lastTick) else { return }
        deliver(output, from: .canvas)
    }

    /// Forgets every touch in progress: nothing is sent and no count stays pending.
    public func cancelPointers() {
        _ = canvas?.cancel()
        inputView?.cancelGesture()
        if let core = latestCore { _ = try? refreshScene(core) }
    }

    /// Selects island `island` on the canvas interaction (a panel button), which then owns the highlight; an index
    /// outside the level or watching changes nothing.
    func selectIsland(_ island: Int) {
        guard let core = latestCore, core.watchState == nil, island >= 0,
              island < core.play.level.islands.count else { return }
        guard let output = canvas?.select(island: island, state: core.playState) else { return }
        deliver(output, from: .canvas)
    }

    /// Whether `output` carries no action, camera change or feedback.
    private static func isQuiet(_ output: ArchipelagoInteractionOutput) -> Bool {
        output.actions.isEmpty && !output.cameraChanged && output.feedback.isEmpty
    }

    /// Handles one interaction output from `source`: a pending count clears the other source's, the source becomes
    /// the active one when it selects or previews, every action is sent, every piece of feedback is shown.
    func deliver(_ output: ArchipelagoInteractionOutput, from source: PuzzleInputSource) {
        if output.pending != nil, let core = latestCore {
            let state: HarmonicArchipelagoState = Self.shown(core).state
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

    /// Refreshes the panel rows and the selection (a pending count changes a reading without an accepted action, so
    /// the shell does not describe the core then).
    private func refreshRows(_ core: HarmonicArchipelagoExperienceCore, controls listed: [ObjectControl]) {
        let shown = Self.shown(core)
        let rows = Self.rows(listed, level: shown.level)
        if mirror.islands != rows.islands { mirror.islands = rows.islands }
        if mirror.bridges != rows.bridges { mirror.bridges = rows.bridges }
        var island: Int?
        var bridge: Int?
        switch shownSelection(watching: shown.watching) {
        case .island(let index)?: island = index
        case .bridge(let index)?: bridge = index
        case nil: break
        }
        if mirror.selectedIsland != island { mirror.selectedIsland = island }
        if mirror.selectedBridge != bridge { mirror.selectedBridge = bridge }
    }

    /// The interaction's feedback for a refused play action: the refused play is copied from the latest core and
    /// asked once more, which gives the typed refusal. Nil for a refusal that is not the play's.
    private func rejection(_ result: ActionResult, move: HarmonicArchipelagoAction,
                           source: PuzzleInputSource) -> [ArchipelagoFeedback]? {
        guard case .rejected(.rule(let code)) = result, let core = latestCore, core.watchState == nil,
              code.hasPrefix(ArchipelagoCodes.codePrefix + ".") else { return nil }
        var copy: HarmonicArchipelagoPlay = core.play
        guard case .failure(let refused) = copy.apply(move) else { return nil }
        let interaction: HarmonicArchipelagoInteraction? = source == .panel ? inputView?.interaction : canvas
        return interaction?.rejected(refused, action: move, state: core.playState)
    }

    /// Shows the announcements of `feedback` and logs the cue presentations.
    private func present(_ feedback: [ArchipelagoFeedback]) {
        let settings: GuideSettings = latestCore?.settings ?? .standard
        for item in feedback {
            switch item {
            case .cue(let cue, island: _):
                cueLog.append(ArchipelagoComfortMapping.cue(cue, comfort: comfort(settings)))
                if cueLog.count > Self.cueLogLimit { cueLog.removeFirst(cueLog.count - Self.cueLogLimit) }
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

    /// The whole number of `value` when it is finite and within ±`limit`, else nil (never traps).
    private static func index(_ value: Double?, limit: Double = 1_000_000) -> Int? {
        guard let value, value.isFinite, abs(value) <= limit else { return nil }
        return Int(value)
    }

    /// The words of a refusal that the play's own feedback does not cover; nil for a play rule's refusal of an
    /// interaction's action. The non-play codes are the shared `PuzzleCoreParts.refusalText`.
    private func refusalText(_ result: ActionResult, control: String, values: [Double],
                             explainPlayRefusal: Bool) -> String? {
        guard case .rejected(let rejection) = result else { return nil }
        guard case .rule(let code) = rejection else { return SceneAnnouncements.notPossible }
        let shared: String? = PuzzleCoreParts.refusalText(
            code: code, codes: ArchipelagoCodes.self, notPossible: SceneAnnouncements.notPossible,
            lockedText: { () -> String? in
                guard let core = latestCore, let number = Self.index(values.first),
                      case .failure(let refusal) = core.progress.open(Self.levelID(number)) else { return nil }
                return refusal.text
            })
        if let shared { return shared }
        // A play rule's refusal is announced by the interaction's feedback when it came from one; a panel button gets
        // the same words here.
        guard control.hasPrefix("island.") || control.hasPrefix("play.") else { return SceneAnnouncements.notPossible }
        guard explainPlayRefusal else { return nil }
        let island: Int? = control.hasPrefix("island.") ? Self.index(values.first) : nil
        return latestCore.map { (core: HarmonicArchipelagoExperienceCore) -> String in
            Self.playRefusalText(code, island: island, level: core.play.level, state: core.playState)
        }
    }

    /// The words of a play rule refusal code `r03-g04.<reason>` (`HarmonicArchipelagoInputMap.refusalText`, the shared
    /// "not possible" text for a reason without words or an unknown code); `island` is the action's island, if any.
    static func playRefusalText(_ code: String, island: Int?, level: HarmonicArchipelagoLevel,
                                state: HarmonicArchipelagoState) -> String {
        let raw: String = String(code.dropFirst(ArchipelagoCodes.codePrefix.count + 1))
        guard let reason = ArchipelagoRejection(rawValue: raw) else { return SceneAnnouncements.notPossible }
        return HarmonicArchipelagoInputMap.refusalText(reason, island: island, level: level, state: state)
            ?? SceneAnnouncements.notPossible
    }

    // MARK: Tutorial and hints

    /// The tutorial's events (R03-G04-07): an accepted tune or set completes step 0; a solve of ha-001 step 1; a solve
    /// of ha-002 step 2.
    private func advanceTutorial(after control: String) {
        guard let core = latestCore else { return }
        if control.hasPrefix("island."), tutorialStep == 0 {
            tutorialStep = 1
        }
        if control == "play.commit", Self.isSolved(core.playState.status) {
            if core.levelID == "ha-001", tutorialStep == 1 { tutorialStep = 2 }
            if core.levelID == "ha-002", tutorialStep == 2 { tutorialStep = 3 }
        }
    }

    /// The guide's acknowledge button: hides the idea card shown, else acknowledges the tutorial's last step.
    func acknowledge() {
        guard let core = latestCore else { return }
        let card: String? = ArchipelagoTutorial.ideaCard(levelID: core.levelID, progress: core.progress,
                                                         enabled: core.settings.tutorial)
        switch GuideAcknowledgement.decide(cardShown: card != nil, cardDismissed: dismissedCards.contains(core.levelID),
                                           tutorialStep: tutorialStep) {
        case .dismissCard:
            dismissedCards.insert(core.levelID)
        case .finishTutorial:
            tutorialStep = GuideAcknowledgement.lastTutorialStep + 1
        case .nothing:
            say(ArchipelagoGuideFeedback.nothingToAcknowledge)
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
        let play: HarmonicArchipelagoPlay = core.play
        hint.request(key: key, search: { () -> String in
            ArchipelagoGuideFeedback.hint(level: play.level, play: play, ladderLevel: key.level).text
        }, shown: { [weak self] in
            guard let self, let core = self.latestCore else { return }
            self.showGuide(core)
        })
    }
}

/// The control panel of Harmonic Archipelago: the shared `PuzzlePanelScaffold` (status lines, the shared buttons and
/// the hosted views, identifiers "ha.<name>") with one row per island and one reading per bridge; labelled buttons
/// only (no segmented picker).
struct HarmonicArchipelagoControls: View {
    /// What the panel shows.
    let mirror: HarmonicArchipelagoMirror
    /// The guide view.
    let guideView: HarmonicArchipelagoGuideView
    /// The holder of the input view.
    let inputHost: SingleViewHost
    /// The level list.
    let levelListView: HarmonicArchipelagoLevelListView
    /// Sends a control with its values through the presenter.
    let sendAction: (String, [Double]) -> Void
    /// Selects an island through the presenter.
    let selectAction: (Int) -> Void
    /// Asks the presenter for the next hint.
    let hintAction: () -> Void

    /// The panel. The hosted views carry their own identifiers ("ha.guide", "ha.input.host", "ha.levels").
    var body: some View {
        PuzzlePanelScaffold(mirror: mirror.status, identifier: { HarmonicArchipelagoPresenter.identifier($0) },
                            hasHint: true, tagsHostedViews: false, levelCount: HarmonicArchipelagoPresenter.levelCount,
                            send: sendAction, hint: hintAction, guide: HostedUIView(guideView),
                            input: HostedUIView(inputHost), levels: HostedUIView(levelListView)) {
            ForEach(mirror.islands) { (row: HarmonicArchipelagoIslandRow) in islandRow(row) }
            ForEach(mirror.bridges) { (row: HarmonicArchipelagoBridgeRow) in
                reading(row.reading, "bridge.\(row.id)")
            }
        }
    }

    /// One island: its readings (`island.i.mode` and `island.i.phase`, or `island.i` when fixed in both), then for an
    /// adjustable island mode −, mode +, phase −, phase + (each selects the island and tunes it by one) and Select.
    private func islandRow(_ island: HarmonicArchipelagoIslandRow) -> some View {
        let selected: Bool = mirror.selectedIsland == island.id
        let name: String = "island.\(island.id)"
        return VStack(alignment: .leading, spacing: 4) {
            if let fixed = island.fixed { reading(fixed, name) }
            if let mode = island.mode { reading(mode, name + ".mode") }
            if let phase = island.phase { reading(phase, name + ".phase") }
            if island.adjustable {
                PuzzlePanelRow {
                    if island.mode != nil {
                        tune(island, kind: "mode", control: "island.tuneMode", by: -1)
                        tune(island, kind: "mode", control: "island.tuneMode", by: 1)
                    }
                    if island.phase != nil {
                        tune(island, kind: "phase", control: "island.tunePhase", by: -1)
                        tune(island, kind: "phase", control: "island.tunePhase", by: 1)
                    }
                    button(selected ? "\(island.label), selected" : "Select \(island.label)", name + ".select",
                           title: selected ? "Selected" : "Select") {
                        selectAction(island.id)
                    }
                }
            }
        }
    }

    /// The button that selects `island` and sends `control` [i, `by`]: identifier "island.i.<kind>.minus" or
    /// "….plus", title "Mode −" / "Mode +" / "Phase −" / "Phase +".
    private func tune(_ island: HarmonicArchipelagoIslandRow, kind: String, control: String,
                      by: Int) -> some View {
        let forward: Bool = by > 0
        let title: String = (kind == "mode" ? "Mode " : "Phase ") + (forward ? "+" : "\u{2212}")
        let label: String = "Tune \(island.label) \(kind) " + (forward ? "forward" : "back")
        return button(label, "island.\(island.id).\(kind)." + (forward ? "plus" : "minus"), title: title) {
            selectAction(island.id)
            sendAction(control, [Double(island.id), Double(by)])
        }
    }

    /// A reading element: the visible "label: value" with the VoiceOver label and value, identifier "ha.<name>".
    private func reading(_ reading: HarmonicArchipelagoReading, _ name: String) -> some View {
        Text("\(reading.label): \(reading.value)")
            .accessibilityLabel(reading.label)
            .accessibilityValue(reading.value)
            .accessibilityIdentifier(HarmonicArchipelagoPresenter.identifier(name))
    }

    /// The shared `PuzzlePanelButton` with accessibility label `label`, identifier "ha.<name>" and visible `title`
    /// (the label when nil).
    private func button(_ label: String, _ name: String, title: String? = nil,
                        action: @escaping () -> Void) -> some View {
        PuzzlePanelButton(label, identifier: HarmonicArchipelagoPresenter.identifier(name), title: title,
                          action: action)
    }
}
#endif
