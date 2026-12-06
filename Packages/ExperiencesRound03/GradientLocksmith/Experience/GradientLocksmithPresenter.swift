// GradientLocksmithPresenter — feature R03-G06-10 (T-R03G0610-012, FR-R03G0610-002, 004, research R7; plan "Context
// lifecycle"; contract specs/r03-g06-10-implementation-lock-and-device-read/contracts/api.md). The adapter of Gradient
// Locksmith to the shared experience host, in the shape of Color Alchemy Spires' presenter (R03-G05-10) but written on
// the shared presenter pieces only: R03-G04-10's `TierSnapshotCache`, `PuzzleCoreParts`, `PuzzleSummaryText`,
// `WarmProgramSet`, `LitEffectSlot`, `PuzzleStatusMirror`, `PuzzlePanelScaffold`, `PuzzleMessenger` and
// `PuzzleHintSearch`, R03-G05-10's P6 … P8 (`QualityTierReading.drawTier`, `PuzzleHintSearch.requestNext`,
// `PuzzleGuideText.show`, `CueLog`, `PuzzleStatusMirror.fill`) and this gate's lifts: Q1 `GuideTutorialState`, Q2
// `LevelSceneCacheSlot`, Q3 `SingleViewHost.installInput`, Q4 `PuzzleMessenger.sendMoves`, Q5
// `PuzzleCoreParts.refusedCopy`, Q6 `PuzzleCoreParts.index` and `presenterRefusal`, Q7 `LevelListView.follow` and Q8
// `PuzzleGuideWiring`. It adds no rule, look or shader: it routes the R03-G06-04 … 09 pieces.
//
// Drawing: the shown play is the open level's play, or the watched copy while watching. The presenter keeps a
// `LockSceneSnapshot` of the shown level at the shown offsets (the pending turn of the active interaction previewed,
// `GradientLocksmithInteraction.previewOffsets`) and tier `core.drawTier`, in a `TierSnapshotCache` whose key is the
// level and the offsets: the scene compiler reads only the level, the offsets and the tier, and the selection, the
// pending turn and the highlight are uniforms or decide the offsets, so a key that differs only in them compiles
// nothing (the slot's drawn key holds all of level, offsets, selection, pending turn, highlight and tier). One
// snapshot is kept per tier; the `LockSceneCache` it is made from lives in a `LevelSceneCacheSlot` and is made again
// when the shown level changes. That snapshot feeds the picking of both interactions and the panel's input view. The
// frame is drawn by `GradientLocksmithLitDrawing` inside the shared `EffectScene`
// (`effectScene(level:offsets:look:reduceFlashing:)`) held by a `LitEffectSlot` (`requiresLitFrame` true): the lit
// drawing owns its own scene cache, so changed offsets are handed over with `update(offsets:)` (only wheels whose mesh
// moved are coded and rebuilt), a changed tier with `apply(_:reduceFlashing:to:)` (look, uniforms and the glow graph),
// and a changed level makes a new effect scene (the drawing is bound to one level). The camera is the canvas
// interaction's bounded orbit; the selected wheel or pin is highlighted (`LockInputSettings.standard.highlightGain`);
// the clues follow `GuideComfort`; the beat is the frame index, held at 0 under Reduce Motion
// (`LockComfortMapping.beat` and `setReduceMotion`); a solve celebrates through the shared `GuideCelebrationClock`.
//
// Lifecycle: `setup` compiles the twelve lit programs (`GradientLocksmithShaders.programOrder`: the backdrop, wheel,
// pins, belt and hub classes, the three highlight variants and the four clue variants) through the registry's program
// cache with a `WarmProgramSet`, so the first frame finds them cached, and sets the effect scene up again (or makes it,
// when a snapshot is already known: the shell describes the prepared core before the host exists). A lit program that
// fails is the lit drawing's own fail-closed fallback: it sets `fallbackReason` and hands drawing to
// `GradientLocksmithGeometryDrawing` (the unlit R03-G06-04 picture); no probe is declared then and the guide notes it
// while clues are on (`LockComfortMapping.notice`). Tests force it through the drawing's seams (``drawing`` →
// `failAfterBuildsForTesting` or `failSetupForTesting`). `teardown` tears the effect scene down (every buffer, program
// and target, the fallback's too), releases the warmed programs and drops the drawing; the next `setup` or frame
// builds it again. `shedCaches` (the memory warning) releases the drawing's GPU objects (rebuilt from its CPU state on
// the next frame), drops the kept snapshots of every other tier and the scene cache (`LevelSceneCacheSlot.drop()`). A
// scene compile error propagates from `draw` (the shell's failure view).
//
// Input: canvas touches go to the presenter's `GradientLocksmithInteraction` (a value, held as a `var`; picking with
// the kept snapshot and the view size); the panel holds `GradientLocksmithInputView` (hardware keys, VoiceOver and
// Switch Control wheels and pins) in a shared `SingleViewHost` ("gl.input.host", installed with `installInput`), with
// its own interaction of the same level. Every action either produces is sent through the `ExperienceActionPort` (the
// engine supplies the tick) by `PuzzleMessenger.sendMoves`; a rule refusal of a play action is turned into feedback by
// `GradientLocksmithInteraction.rejected(_:action:state:)` with the refusal of a copy of the refused play
// (`PuzzleCoreParts.refusedCopy`), other refusals into words (`PuzzleCoreParts.presenterRefusal`). The latest source to
// select or preview a turn owns the highlight and the preview. Both interactions are made again when the shown level
// changes.
//
// Panel: the shared `PuzzlePanelScaffold` (identifiers "gl.…": level, moves, status, message, the shared Undo, Redo,
// Restart, Check ("gl.commit"), Hint, level, watching and settings buttons) with Locksmith's rows: per wheel its
// reading ("gl.wheel.w", `GradientLocksmithInputMap.controls`), the wheel picker (one button per wheel, "gl.choose.w";
// labelled buttons, no segmented picker), the chosen wheel ("gl.picked"), Turn left ("gl.turn-left": `lock.turn [w,
// −1]` of the chosen wheel) and Turn right ("gl.turn-right": `lock.turn [w, 1]`), then per pin its reading
// ("gl.pin.p"). Then the guide view ("gl.guide", feedback sentence first, the clue-fallback note), the input host and
// the level list ("gl.levels"). The picker's choice follows the interactions too: a wheel an interaction selects
// becomes the chosen one, so the turn buttons act on what was chosen last by any source. Hints are the core's ladder
// (`hint.next`); the hint sentence of the ladder's level is searched off the main actor.
//
// Words: the summary (`PuzzleSummaryText`, prefix "Gradient Locksmith.") reads every wheel
// (`GradientLocksmithInputMap.wheelValue`: kind, sector, shown hues and clashes) and every pin (`pinValue`: seam,
// spoke, inner, needed and shown hue, holds or differs), then the moves, the outcome and `LockGuideFeedback.sentence`.
//
// Probes (FR-R03G0610-004): `GradientLocksmithFrameProbes.frameProbes` of the Scene target (backdrop-top-left and
// backdrop-bottom-left, `dark`): the lit drawing clears black and its backdrop is dark at every tier. None before a
// frame of the lit drawing has been drawn or while it falls back (`LitEffectSlot.probesAllowed`). `probeValues(_:)`
// gives the core's state for tests as the pairs `level` → "gl-001", `solved` → "false".
//
// No purchase, store, network or clock-driven rule: only presentation reads the event clock (the gesture timeouts).
#if os(iOS)
import Foundation
import GradientLocksmithCore
import GradientLocksmithScene
import SwiftUI
import UIKit
import VisualCoreEffects
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes
import VisualCoreUI

/// One wheel row of the panel: the wheel's index and its reading.
struct GradientLocksmithWheelRow: Equatable, Identifiable {
    /// The wheel index, 0 … wheels − 1 (0 the core).
    let id: Int
    /// The spoken label, for example "Wheel 2".
    let label: String
    /// The VoiceOver value, for example "free; sector 1 of 6; shows hue 4 (triangle, two marks) at spoke 1".
    let value: String
    /// Whether the wheel is free (a turn button press can move it; a fixed or geared wheel answers with its refusal).
    let free: Bool
}

/// One pin row of the panel: the pin's index and its reading.
struct GradientLocksmithPinRow: Equatable, Identifiable {
    /// The pin index, 0 … pins − 1.
    let id: Int
    /// The spoken label, for example "Pin 1".
    let label: String
    /// The VoiceOver value, for example "between wheel 1 and wheel 2, spoke 1: inner …, needs …, shows …, differs".
    let value: String
}

/// What the controls show: the shared status lines plus Locksmith's wheel and pin rows and the picker's choice.
@MainActor
@Observable
final class GradientLocksmithMirror {
    /// The shared status the panel scaffold reads (level, moves, status, message, watching, settings, summary).
    let status: PuzzleStatusMirror = PuzzleStatusMirror()
    /// The wheel rows of the shown level, core first.
    var wheels: [GradientLocksmithWheelRow] = []
    /// The pin rows of the shown level, in level order.
    var pins: [GradientLocksmithPinRow] = []
    /// The wheel chosen for Turn left and Turn right, nil without one.
    var pickedWheel: Int?
    /// The words of the choice, for example "Wheel 2" ("Nothing chosen" without one).
    var pickedText: String = GradientLocksmithPresenter.nothingChosenText
}

/// The part of a drawn scene that decides its meshes: the shown level and the shown offsets.
struct GradientLocksmithMeshKey: Hashable {
    /// The level id.
    let levelID: String
    /// The offsets drawn (the pending turn previewed).
    let offsets: LockOffsets
}

/// The key of a drawn scene: the shown level and offsets, the selection, the pending turn, the highlight and the tier.
struct GradientLocksmithSnapshotKey: Equatable {
    /// The level id.
    let levelID: String
    /// The offsets drawn (the pending turn previewed).
    let offsets: LockOffsets
    /// The active interaction's selection, nil without one (it decides nothing compiled).
    let selection: LockSelection?
    /// The pending turn previewed, nil without one (it decided `offsets`).
    let pending: LockPendingTurn?
    /// The wheel or pin highlighted (a uniform only), nil without one.
    let highlight: LockSelection?
    /// The quality tier, 0 … 3.
    let tier: Int

    /// The key without the selection, the pending turn, the highlight and the tier: the part that decides the meshes
    /// of one tier.
    var meshKey: GradientLocksmithMeshKey {
        GradientLocksmithMeshKey(levelID: levelID, offsets: offsets)
    }
}

/// The presenter of Gradient Locksmith (see the file header): the lit drawing with its unlit fallback, the input view,
/// the guide and the level list over a `GradientLocksmithExperienceCore`.
///
/// Cost: a frame draws the lit scene (one draw per part plus the backdrop) and compiles a snapshot only when the shown
/// level, offsets or tier changed; a description is O(wheels · sectors + pins). Deterministic apart from the event
/// clock of the gesture timeouts and when an off-main hint search finishes.
@MainActor
public final class GradientLocksmithPresenter: ExperiencePresenter {
    /// The pure core this presenter draws.
    public typealias Core = GradientLocksmithExperienceCore

    /// Who draws the highlight: the interaction that last selected or previewed, or the panel's picker.
    enum HighlightOwner: Equatable {
        /// The active interaction's selection.
        case interaction
        /// The picker's chosen wheel.
        case picker
    }

    /// The most cue presentations kept in ``cueLog``.
    nonisolated static let cueLogLimit: Int = 64
    /// The level count, 100.
    nonisolated static let levelCount: Int = GradientLocksmithExperienceCore.levelNumbers.upperBound
    /// The prefix of every panel identifier: "gl." (the guide's "gl.guide…" and the list's "gl.levels…" share it).
    nonisolated static let identifierPrefix: String = "gl."
    /// The identifier of the input view's holder.
    static let inputHostIdentifier: String = "gl.input.host"
    /// The summary's first words.
    nonisolated static let summaryPrefix: String = "Gradient Locksmith."
    /// The play move controls (the tutorial's first step).
    nonisolated static let moveControls: Set<String> = ["lock.turn"]
    /// The tutorial's two levels.
    nonisolated static let tutorialLevels: (first: String, second: String) = ("gl-001", "gl-002")
    /// The prefixes of the play controls (a refusal of another control is "not possible").
    nonisolated static let playPrefixes: [String] = ["lock.", "play."]
    /// The words of the picker without a chosen wheel.
    nonisolated static let nothingChosenText: String = "Nothing chosen"

    /// Whether Reduce Motion is on.
    let reduceMotion: Bool
    /// Whether Reduce Flashing is on.
    let reduceFlashing: Bool
    /// What the controls show.
    let mirror: GradientLocksmithMirror = GradientLocksmithMirror()
    /// The guide panel (tutorial, idea card, feedback, note; "gl.guide").
    let guideView: GradientLocksmithGuideView = GradientLocksmithGuideView()
    /// The level list ("gl.levels").
    let levelListView: GradientLocksmithLevelListView =
        GradientLocksmithLevelListView(list: LockLevelList(progress: .fresh), progress: .fresh)
    /// The holder of the panel's input view ("gl.input.host"), swapped per level; the old view's gesture is cancelled.
    let inputHost: SingleViewHost = SingleViewHost(identifier: GradientLocksmithPresenter.inputHostIdentifier)
    /// The effect scene around the lit drawing with what it was drawn with (shared, L8).
    let slot: LitEffectSlot<EffectScene, GradientLocksmithLitDrawing, GradientLocksmithSnapshotKey> =
        LitEffectSlot(requiresLitFrame: true, lit: { (scene: EffectScene) -> GradientLocksmithLitDrawing? in
            GradientLocksmithLitDrawing.litDrawing(of: scene)
        })
    /// The system flags read for the clues (tests replace it).
    var systemFlags: @MainActor () -> GuideSystemFlags = {
        GuideSystemFlags(differentiateWithoutColor: UIAccessibility.shouldDifferentiateWithoutColor)
    }
    /// The event clock of the gesture timeouts, the `UITouch.timestamp` clock (tests replace it).
    var eventClock: @MainActor () -> Double = { ProcessInfo.processInfo.systemUptime }

    /// The canvas interaction of the shown level (a value, mutated in place); nil before the first core.
    private(set) var canvas: GradientLocksmithInteraction?
    /// The level id the interactions belong to.
    private(set) var interactionLevelID: String?
    /// The source that last selected or previewed a turn.
    private(set) var activeSource: PuzzleInputSource = .canvas
    /// Who draws the highlight.
    private(set) var highlightOwner: HighlightOwner = .interaction
    /// The latest core seen.
    private(set) var latestCore: GradientLocksmithExperienceCore?
    /// The last canvas size in points (the aspect a new canvas interaction is framed for); nil before a touch.
    private var canvasSize: Vec2?
    /// The kept snapshot per tier, keyed by level and offsets (shared, L4).
    private var scenes: TierSnapshotCache<GradientLocksmithMeshKey, LockSceneSnapshot> = TierSnapshotCache()
    /// The scene cache of the level last compiled (shared, Q2); empty before the first compile and after `shedCaches`.
    private let cacheSlot: LevelSceneCacheSlot<LockSceneCache> = LevelSceneCacheSlot()
    /// The snapshot shown now (picking and the input view).
    private(set) var currentSnapshot: LockSceneSnapshot?
    /// The level of ``currentSnapshot``.
    private(set) var currentLevel: GradientLocksmithLevel?
    /// The offsets of ``currentSnapshot`` (the pending turn previewed).
    private(set) var currentOffsets: LockOffsets?
    /// The key of ``currentSnapshot`` with the shown selection, pending turn and highlight.
    private(set) var currentKey: GradientLocksmithSnapshotKey?
    /// The level the effect scene's lit drawing was made for.
    private var drawnLevelID: String?
    /// The programs compiled in `setup`, released in `teardown` (shared, L7).
    private var warm: WarmProgramSet = WarmProgramSet()
    /// The port of the controls (set by `makeControls`, `send` and `pointer`).
    private weak var port: ExperienceActionPort?
    /// The tutorial step and the dismissed idea cards (shared, Q1).
    private var tutorial: GuideTutorialState<LockTutorial> = GuideTutorialState(
        moveControls: GradientLocksmithPresenter.moveControls, first: GradientLocksmithPresenter.tutorialLevels.first,
        second: GradientLocksmithPresenter.tutorialLevels.second)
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
    private var cues: CueLog<GuideCuePresentation> = CueLog(limit: GradientLocksmithPresenter.cueLogLimit)
    /// The presentations of the refusal cues, oldest first (tests and diagnostics).
    var cueLog: [GuideCuePresentation] { cues.entries }

    /// A presenter with the given accessibility settings.
    init(reduceMotion: Bool, reduceFlashing: Bool) {
        self.reduceMotion = reduceMotion
        self.reduceFlashing = reduceFlashing
        PuzzleGuideWiring.wire(self, guide: guideView, levels: levelListView,
                               acknowledge: { (owner: GradientLocksmithPresenter) in owner.acknowledge() },
                               hint: { (owner: GradientLocksmithPresenter) in owner.requestHint() },
                               open: { (owner: GradientLocksmithPresenter, id: String) in owner.openLevel(id) },
                               refused: { (owner: GradientLocksmithPresenter, text: String) in owner.say(text) })
    }

    // MARK: Values read from the core

    /// The tier drawn: the core's, clamped to the look table (`QualityTierReading.drawTier`, P6).
    static func drawTier(_ core: GradientLocksmithExperienceCore) -> Int {
        core.drawTier(lookCount: LockLookTable.standard.tiers.count)
    }

    /// The core's state for tests: `level` → the open level id, `solved` → "true" while the open play is solved.
    static func probeValues(_ core: GradientLocksmithExperienceCore) -> [String: String] {
        core.probeValues
    }

    /// The control and values of a play action of an interaction (the engine supplies the tick).
    nonisolated static func control(for move: GradientLocksmithAction) -> (control: String, values: [Double]) {
        switch move {
        case .turn(let wheel, let direction, _, _): ("lock.turn", [Double(wheel), Double(direction)])
        case .undo: ("play.undo", [])
        case .redo: ("play.redo", [])
        case .restart: ("play.restart", [])
        case .commit: ("play.commit", [])
        }
    }

    /// The panel identifier of element `name`: "gl." and the name.
    nonisolated static func identifier(_ name: String) -> String {
        identifierPrefix + name
    }

    /// The twelve lit programs in draw order (`GradientLocksmithShaders.programOrder`), named by their fragment, for
    /// the shared `WarmProgramSet`.
    static func programSources() -> [(name: String, source: () throws -> LitProgramSource)] {
        GradientLocksmithShaders.programOrder.map { (classIndex: Int) in
            (name: GradientLocksmithShaders.fragmentName(program: classIndex),
             source: { GradientLocksmithShaders.programSource(classIndex: classIndex) })
        }
    }

    // MARK: Scene

    /// The snapshot of `level` at `offsets` and `tier`: the kept one of that tier when its key matches, else a cache
    /// snapshot from the level's scene cache (made again for another level, Q2).
    private func compiled(_ level: GradientLocksmithLevel, offsets: LockOffsets,
                          tier: Int) throws -> LockSceneSnapshot {
        let key: GradientLocksmithMeshKey = GradientLocksmithMeshKey(levelID: level.id, offsets: offsets)
        return try scenes.value(key: key, tier: tier) {
            try cacheSlot.borrow(levelID: level.id, make: { LockSceneCache(level: level) }) {
                (cache: inout LockSceneCache) -> LockSceneSnapshot in
                try cache.snapshot(offsets: offsets, tier: tier)
            }
        }
    }

    /// Scene compilations since creation (tests: a frame without a change compiles nothing).
    var compileCount: Int { scenes.compileCount }

    /// The panel's input view shown, nil before the first level.
    private var inputView: GradientLocksmithInputView? { inputHost.shown as? GradientLocksmithInputView }

    /// The interaction that last selected or previewed a turn: the panel's input view's or the canvas'.
    private var activeInteraction: GradientLocksmithInteraction? {
        if activeSource == .panel, let interaction = inputView?.interaction { return interaction }
        return canvas
    }

    /// The highlight shown: the picker's wheel or the active interaction's selection; none while watching.
    private func shownHighlight(watching: Bool) -> LockSelection? {
        guard !watching else { return nil }
        switch highlightOwner {
        case .picker:
            return mirror.pickedWheel.map { (wheel: Int) -> LockSelection in .wheel(wheel) }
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
    /// empty choice) when the shown level changed, then the snapshot at the shown offsets (compiled only when its mesh
    /// key changed).
    @discardableResult
    private func refreshScene(_ core: GradientLocksmithExperienceCore) throws -> LockSceneSnapshot {
        let shown = core.shown
        let tier: Int = Self.drawTier(core)
        if interactionLevelID != shown.level.id || canvas == nil {
            let base: LockSceneSnapshot = try compiled(shown.level, offsets: shown.state.offsets, tier: tier)
            canvas = GradientLocksmithInteraction(level: shown.level, snapshot: base, aspect: canvasAspect)
            // Set before the swap, so nothing the old view still delivers makes the interactions again.
            interactionLevelID = shown.level.id
            inputHost.installInput(GradientLocksmithInputView()) { [weak self] (output: LockInteractionOutput) in
                self?.deliver(output, from: .panel)
            }
            activeSource = .canvas
            highlightOwner = .interaction
            mirror.pickedWheel = nil
            slot.drawnOrbit = nil
        }
        let interaction: GradientLocksmithInteraction? = shown.watching ? nil : activeInteraction
        let pending: LockPendingTurn? = interaction?.pending
        let offsets: LockOffsets = interaction?.previewOffsets(shown.state) ?? shown.state.offsets
        let snapshot: LockSceneSnapshot = try compiled(shown.level, offsets: offsets, tier: tier)
        currentSnapshot = snapshot
        currentLevel = shown.level
        currentOffsets = offsets
        currentKey = GradientLocksmithSnapshotKey(levelID: shown.level.id, offsets: offsets,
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

    /// Compiles the twelve lit programs through the registry's cache and sets the effect scene up again, or makes it
    /// when a snapshot is already known. A program that fails is recorded in ``warmFailure``; the lit drawing then
    /// takes its unlit fallback on the first frame.
    ///
    /// Cost: twelve program compiles on a cold registry (cache hits otherwise) plus the effect scene's setup.
    public func setup(_ context: RenderContext) throws {
        warm.warm(Self.programSources(), registry: context.resources)
        if try !slot.setUpAgain(context), let level = currentLevel, let offsets = currentOffsets,
           let core = latestCore {
            _ = try makeEffect(level: level, offsets: offsets, tier: Self.drawTier(core), context: context)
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

    /// The effect scene around a new lit drawing of `level` at `offsets` and `tier`'s look, set up on `context`.
    private func makeEffect(level: GradientLocksmithLevel, offsets: LockOffsets, tier: Int,
                            context: RenderContext) throws -> EffectScene {
        let look: LockLook = LockLookTable.standard.tiers[tier]
        let made: EffectScene = try slot.install(key: currentKey, tier: tier, context: context) {
            GradientLocksmithLitDrawing.effectScene(level: level, offsets: offsets, look: look,
                                                    reduceFlashing: reduceFlashing)
        }
        drawnLevelID = level.id
        return made
    }

    /// The effect scene around the lit drawing, nil before setup and after teardown.
    var effect: EffectScene? { slot.effect }

    /// The lit drawing inside the effect scene, nil without one (tests force the fallback through its seams).
    var drawing: GradientLocksmithLitDrawing? { slot.drawing }

    /// Whether a frame of the lit drawing (not its fallback) has been drawn since the effect scene was made.
    var litFrameDrawn: Bool { slot.litFrameDrawn }

    /// Draws the shown play of `core` at the core's tier (see the file header).
    ///
    /// The slot steps (level drop, mesh, tier, camera and the render that notes the frame and reports a fallback flip)
    /// are the shared `LitEffectSlot` frame steps, lift B1 of feature R03-G07-10; the uniforms stay here, between the
    /// camera and the render, as before.
    ///
    /// Cost: one lit frame; a snapshot compile only when the shown level, offsets or tier changed.
    public func draw(_ core: GradientLocksmithExperienceCore, tier: Int, context: RenderContext,
                     frame: FrameInfo) throws {
        follow(core)
        try refreshScene(core)
        let drawTier: Int = Self.drawTier(core)
        let shown = core.shown
        let offsets: LockOffsets = currentOffsets ?? shown.state.offsets
        // The lit drawing is bound to one level: another level gets a new effect scene.
        slot.dropIfLevelChanged(shown.level.id, drawn: &drawnLevelID, context: context)
        let scene: EffectScene = try slot.effect ?? makeEffect(level: shown.level, offsets: offsets, tier: drawTier,
                                                               context: context)
        guard let lit = slot.drawing else { return }
        slot.syncMesh(currentKey, meshChanged: { $0?.meshKey != $1?.meshKey },
                      update: { (drawing: GradientLocksmithLitDrawing) in drawing.update(offsets: offsets) })
        slot.syncTier(drawTier) { (effect: EffectScene) in
            GradientLocksmithLitDrawing.apply(LockLookTable.standard.tiers[drawTier], reduceFlashing: reduceFlashing,
                                              to: effect)
        }
        slot.syncOrbit(canvas?.orbit) { (drawing: GradientLocksmithLitDrawing) in
            if let canvas { drawing.camera = canvas.camera }
        }
        let guide: GuideComfort = comfort(core.settings)
        lit.setReduceMotion(guide.reduceMotion)
        lit.setHighlight(shownHighlight(watching: shown.watching), gain: LockInputSettings.standard.highlightGain)
        lit.setClues(guide.clues)
        lit.setBeat(LockComfortMapping.beat(frame.index, comfort: guide))
        lastCelebration = celebrationFactor(shown.state, time: frame.time)
        lit.setCelebration(factor: lastCelebration)
        advanceGestureClocks()
        try slot.renderNoting(scene, lit: lit, context: context, frame: frame, fallbackFlipped: { showGuide(core) })
    }

    /// The celebration glow of `state` at frame time `time`: 1 unless solved; from the first frame that shows a solve,
    /// the shared `GuideCelebrationClock` (the reduced ramp under Reduce Motion or Reduce Flashing).
    private func celebrationFactor(_ state: GradientLocksmithState, time: Double) -> Double {
        celebration.factor(solved: Core.isSolved(state), fingerprint: state.fingerprint, time: time,
                           reduced: reduceMotion || reduceFlashing)
    }

    /// Advances both interactions' gesture timeouts to the event clock; a canvas output is delivered when it carries
    /// anything or changed the selection or the pending turn (`GradientLocksmithInteraction.isQuiet(_:before:)`).
    private func advanceGestureClocks() {
        let now: Double = eventClock()
        guard now.isFinite else { return }
        inputView?.time(now: now)
        guard let before = canvas, let output = canvas?.time(now: now) else { return }
        if !GradientLocksmithInteraction.isQuiet(output, before: before) {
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

    /// The probes of a drawn frame: `GradientLocksmithFrameProbes.frameProbes` (the two left backdrop corners,
    /// `dark`); none before a frame of the lit drawing has been drawn or while it falls back to the unlit picture.
    /// They do not depend on pixels read back or on the core.
    ///
    /// Cost: O(1).
    public func probes(_ core: GradientLocksmithExperienceCore) -> [FrameProbe] {
        guard slot.probesAllowed else { return [] }
        return GradientLocksmithFrameProbes.frameProbes
    }

    // MARK: State in words

    /// Takes `core` in: the level list (Q7), the tutorial step (Q1) and the hint follow it.
    private func follow(_ core: GradientLocksmithExperienceCore) {
        latestCore = core
        tutorial.follow(core.progress)
        levelListView.follow(core.progress)
        hint.follow(current: core.hintKey)
    }

    /// The wheel and pin rows of the shown play (`GradientLocksmithInputMap.controls`: every wheel, id w, then every
    /// pin, id `GradientLocksmithPicking.pinElementBase` + p).
    static func rows(level: GradientLocksmithLevel, state: GradientLocksmithState)
        -> (wheels: [GradientLocksmithWheelRow], pins: [GradientLocksmithPinRow]) {
        var wheels: [GradientLocksmithWheelRow] = []
        var pins: [GradientLocksmithPinRow] = []
        let pinBase: Int = GradientLocksmithPicking.pinElementBase
        for control in GradientLocksmithInputMap.controls(level: level, state: state) {
            let id: Int = control.id
            if id >= 0, id < level.wheels.count {
                wheels.append(GradientLocksmithWheelRow(id: id, label: control.label, value: control.value,
                                                        free: level.wheels[id].kind == .free))
            } else if id >= pinBase, id - pinBase < level.pins.count {
                pins.append(GradientLocksmithPinRow(id: id - pinBase, label: control.label, value: control.value))
            }
        }
        return (wheels, pins)
    }

    /// The summary readings of `state` on `level`: every wheel (`GradientLocksmithInputMap.wheelValue`) and every pin
    /// (`pinValue`), in level order.
    nonisolated static func readings(level: GradientLocksmithLevel,
                                     state: GradientLocksmithState) -> [(label: String, value: String)] {
        var list: [(label: String, value: String)] = []
        for wheel in level.wheels.indices {
            list.append((label: GradientLocksmithInputMap.wheelLabel(wheel),
                         value: GradientLocksmithInputMap.wheelValue(wheel, level: level, offsets: state.offsets)))
        }
        for pin in level.pins.indices {
            list.append((label: GradientLocksmithInputMap.pinLabel(pin),
                         value: GradientLocksmithInputMap.pinValue(pin, level: level, offsets: state.offsets)))
        }
        return list
    }

    /// The status sentence of the shown play (`LockGuideFeedback.sentence`), nil while playing.
    private static func sentence(_ core: GradientLocksmithExperienceCore) -> String? {
        let shown = core.shown
        return LockGuideFeedback.sentence(for: shown.state.status, level: shown.level, offsets: shown.state.offsets)
    }

    /// The state in words (`PuzzleSummaryText`, prefix "Gradient Locksmith."): the level, watching, every wheel's and
    /// pin's reading, the moves, the outcome and the status sentence, then the tutorial instruction, the hint and the
    /// last message. Also refreshes the panel and the guide.
    ///
    /// Cost: O(wheels · sectors + pins).
    public func describe(_ core: GradientLocksmithExperienceCore) -> String {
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
    private func showGuide(_ core: GradientLocksmithExperienceCore) {
        let enabled: Bool = core.settings.tutorial
        let instruction: String? = tutorial.instruction(levelID: core.levelID, enabled: enabled)
        let card: String? = tutorial.card(levelID: core.levelID, progress: core.progress, enabled: enabled)
        let note: String? = LockComfortMapping.notice(comfort: comfort(core.settings),
                                                      fallbackActive: drawing?.fallbackReason != nil)
        PuzzleGuideText.show(on: guideView, tutorial: instruction, card: card, status: Self.sentence(core),
                             message: message, hint: hintText, watch: core.watchText, hintLevel: core.hintLevel,
                             note: note)
    }

    // MARK: Controls

    /// The panel: the shared scaffold (status lines and buttons, sent through ``send(_:_:port:explainPlayRefusal:)``)
    /// with the wheel, picker, Turn left, Turn right and pin rows, the guide, the input view and the level list, each
    /// UIKit view wrapped with the shared `HostedUIView`.
    ///
    /// Cost: O(1) to make; the view's body is O(wheels + pins).
    public func makeControls(_ port: ExperienceActionPort) -> AnyView {
        self.port = port
        return AnyView(GradientLocksmithControls(
            mirror: mirror, guideView: guideView, inputHost: inputHost, levelListView: levelListView,
            sendAction: { [weak self] (control: String, values: [Double]) in self?.send(control, values, port: port) },
            pickWheel: { [weak self] (wheel: Int) in self?.pickWheel(wheel) },
            turnAction: { [weak self] (direction: Int) in self?.turnPicked(direction) },
            hintAction: { [weak self] in self?.requestHint() }))
    }

    /// Canvas gestures turn wheels.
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
        let state: GradientLocksmithState = core.shown.state
        guard let output = canvas?.handle(event, viewport: viewSize, snapshot: snapshot, state: state,
                                          tick: state.lastTick) else { return }
        deliver(output, from: .canvas)
    }

    /// Forgets every touch in progress: nothing is sent and no pending turn stays.
    ///
    /// Cost: O(1) plus one snapshot refresh.
    public func cancelPointers() {
        _ = canvas?.cancel()
        inputView?.cancelGesture()
        if let core = latestCore { _ = try? refreshScene(core) }
    }

    /// Chooses wheel `wheel` for Turn left and Turn right (a picker button), which then owns the highlight, and
    /// announces its reading; a wheel outside the shown play, or watching, changes nothing. Fixed and geared wheels
    /// may be chosen: a turn of them is refused with the game's words.
    func pickWheel(_ wheel: Int) {
        guard let core = latestCore, core.watchState == nil else { return }
        let level: GradientLocksmithLevel = core.play.level
        guard wheel >= 0, wheel < level.wheels.count else { return }
        mirror.pickedWheel = wheel
        highlightOwner = .picker
        refreshPicked()
        say(GradientLocksmithInputMap.wheelReading(wheel, level: level, offsets: core.playState.offsets))
    }

    /// Turn left (−1, anticlockwise) or Turn right (+1, clockwise): `lock.turn [w, direction]` of the chosen wheel,
    /// or "Select a wheel first" (`GradientLocksmithInputMap.selectWheelFirst`) without one.
    func turnPicked(_ direction: Int) {
        guard let port else { return }
        guard let wheel = mirror.pickedWheel else {
            say(GradientLocksmithInputMap.selectWheelFirst)
            return
        }
        send("lock.turn", [Double(wheel), Double(direction)], port: port)
    }

    /// Opens level `id` of the level list (`level.open [n]`); nothing without a port or for an id outside the catalog.
    func openLevel(_ id: String) {
        guard let port, let number = Core.levelNumber(of: id) else { return }
        send("level.open", [Double(number)], port: port)
    }

    /// Handles one interaction output from `source`: the source becomes the active one (and owns the highlight) when
    /// it selects or previews a turn, a selected wheel becomes the picker's choice, every action is sent
    /// (`PuzzleMessenger.sendMoves`, Q4), every piece of feedback is shown.
    func deliver(_ output: LockInteractionOutput, from source: PuzzleInputSource) {
        if output.selection != nil || output.pending != nil {
            activeSource = source
            highlightOwner = .interaction
        }
        if let core = latestCore, core.watchState == nil, case .wheel(let wheel)? = output.selection, wheel >= 0,
           wheel < core.play.level.wheels.count {
            mirror.pickedWheel = wheel
        }
        present(output.feedback)
        PuzzleMessenger.sendMoves(
            output.actions, port: self.port, control: { (move: GradientLocksmithAction) in Self.control(for: move) },
            send: { (control: String, values: [Double], held: ExperienceActionPort) -> ActionResult in
                self.send(control, values, port: held, explainPlayRefusal: false)
            },
            refused: { (result: ActionResult, move: GradientLocksmithAction) in
                if let feedback = self.rejection(result, move: move, source: source) { self.present(feedback) }
            })
        if let core = latestCore {
            _ = try? refreshScene(core)
            refreshRows(core)
            showGuide(core)
        }
    }

    /// Refreshes the panel rows and the choice (a selection or a pending turn changes a reading without an accepted
    /// action, so the shell does not describe the core then).
    private func refreshRows(_ core: GradientLocksmithExperienceCore) {
        let shown = core.shown
        let rows = Self.rows(level: shown.level, state: shown.state)
        if mirror.wheels != rows.wheels { mirror.wheels = rows.wheels }
        if mirror.pins != rows.pins { mirror.pins = rows.pins }
        refreshPicked()
    }

    /// Refreshes the words of the choice: the chosen wheel's label, or "Nothing chosen".
    private func refreshPicked() {
        let text: String = mirror.pickedWheel.map { GradientLocksmithInputMap.wheelLabel($0) }
            ?? Self.nothingChosenText
        if mirror.pickedText != text { mirror.pickedText = text }
    }

    /// The interaction's feedback for a refused play action (`PuzzleCoreParts.refusedCopy`, Q5): the refused play is
    /// copied from the latest core and asked once more, which gives the typed refusal. Nil for a refusal that is not
    /// the play's.
    private func rejection(_ result: ActionResult, move: GradientLocksmithAction,
                           source: PuzzleInputSource) -> [LockFeedback]? {
        let interaction: GradientLocksmithInteraction? = source == .panel ? inputView?.interaction : canvas
        return PuzzleCoreParts.refusedCopy(
            result, core: latestCore,
            apply: { (play: inout GradientLocksmithPlay) -> Result<GradientLocksmithState, ActionRejected> in
                play.apply(move)
            },
            answer: { (refused: ActionRejected, core: GradientLocksmithExperienceCore) -> [LockFeedback]? in
                interaction?.rejected(refused, action: move, state: core.playState)
            })
    }

    /// Shows the announcements of `feedback` and logs the cue presentations.
    private func present(_ feedback: [LockFeedback]) {
        let settings: GuideSettings = latestCore?.settings ?? .standard
        for item in feedback {
            switch item {
            case .cue(let cue):
                cues.append(LockComfortMapping.cue(cue, comfort: comfort(settings)))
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
                                  PuzzleCoreParts.presenterRefusal(
                                      result, control: control, values: values, core: self.latestCore,
                                      playPrefixes: Self.playPrefixes, explainPlayRefusal: explainPlayRefusal,
                                      notPossible: SceneAnnouncements.notPossible,
                                      playText: { (code: String, core: GradientLocksmithExperienceCore) -> String in
                                          let wheel: Int? = control == "lock.turn"
                                              ? PuzzleCoreParts.index(values.first) : nil
                                          return Self.playRefusalText(code, wheel: wheel, level: core.play.level,
                                                                      state: core.playState)
                                      })
                              })
    }

    /// The words of a play rule refusal code `r03-g06.<reason>` (`GradientLocksmithInputMap.refusalText`: the
    /// level-ended text of the state for `levelEnded`, "Wheel w is fixed", "Wheel w follows wheel d — turn wheel d",
    /// the shared no-moves, undo and redo texts; the shared "not possible" text for a reason without words or an
    /// unknown code); `wheel` is the turned wheel, if any (dropped when outside the level).
    static func playRefusalText(_ code: String, wheel: Int?, level: GradientLocksmithLevel,
                                state: GradientLocksmithState) -> String {
        let head: String = LockCodes.codePrefix + "."
        guard code.hasPrefix(head),
              let reason = LockRejectReason(rawValue: String(code.dropFirst(head.count))) else {
            return SceneAnnouncements.notPossible
        }
        let usedWheel: Int? = wheel.flatMap { $0 >= 0 && $0 < level.wheels.count ? $0 : nil }
        return GradientLocksmithInputMap.refusalText(reason, wheel: usedWheel, level: level, state: state)
            ?? SceneAnnouncements.notPossible
    }

    // MARK: Tutorial and hints

    /// The tutorial's events (`GuideTutorialState.advance`, Q1): an accepted turn completes step 0; a solve of gl-001
    /// step 1; a solve of gl-002 step 2.
    private func advanceTutorial(after control: String) {
        guard let core = latestCore else { return }
        tutorial.advance(after: control, solved: core.isSolved, levelID: core.levelID)
    }

    /// The guide's acknowledge button (`GuideTutorialState.acknowledge`, Q1): hides the idea card shown, else
    /// acknowledges the tutorial's last step; with nothing to acknowledge it says so.
    func acknowledge() {
        guard let core = latestCore else { return }
        if tutorial.acknowledge(levelID: core.levelID, progress: core.progress,
                                enabled: core.settings.tutorial) == .nothing {
            say(LockGuideFeedback.nothingToAcknowledge)
            return
        }
        showGuide(core)
    }

    /// The hint buttons (`PuzzleHintSearch.requestNext`, P7): sends `hint.next` (the core's ladder one level up,
    /// capped at 3), then searches the hint sentence of the new level for the shown play off the main actor.
    func requestHint() {
        hint.requestNext(port: port, core: { self.latestCore },
                         send: { (port: ExperienceActionPort) -> ActionResult in
                             self.send("hint.next", [], port: port)
                         },
                         search: { (play: GradientLocksmithPlay, ladderLevel: Int) -> String in
                             LockGuideFeedback.hintSentence(
                                 LockGuideFeedback.hint(level: play.level, play: play, ladderLevel: ladderLevel),
                                 level: play.level)
                         },
                         shown: { [weak self] in
                             guard let self, let core = self.latestCore else { return }
                             self.showGuide(core)
                         })
    }
}

/// The control panel of Gradient Locksmith: the shared `PuzzlePanelScaffold` (status lines, the shared buttons and the
/// hosted views, identifiers "gl.<name>") with one reading per wheel, the wheel picker, Turn left, Turn right and one
/// reading per pin; labelled buttons only (no segmented picker).
struct GradientLocksmithControls: View {
    /// What the panel shows.
    let mirror: GradientLocksmithMirror
    /// The guide view.
    let guideView: GradientLocksmithGuideView
    /// The holder of the input view.
    let inputHost: SingleViewHost
    /// The level list.
    let levelListView: GradientLocksmithLevelListView
    /// Sends a control with its values through the presenter.
    let sendAction: (String, [Double]) -> Void
    /// Chooses a wheel through the presenter.
    let pickWheel: (Int) -> Void
    /// Turns the chosen wheel by a direction (−1 left, +1 right) through the presenter.
    let turnAction: (Int) -> Void
    /// Asks the presenter for the next hint.
    let hintAction: () -> Void

    /// The panel. The hosted views carry their own identifiers ("gl.guide", "gl.input.host", "gl.levels").
    var body: some View {
        PuzzlePanelScaffold(mirror: mirror.status, identifier: { GradientLocksmithPresenter.identifier($0) },
                            hasHint: true, tagsHostedViews: false, levelCount: GradientLocksmithPresenter.levelCount,
                            send: sendAction, hint: hintAction, guide: HostedUIView(guideView),
                            input: HostedUIView(inputHost), levels: HostedUIView(levelListView)) {
            ForEach(mirror.wheels) { (row: GradientLocksmithWheelRow) in
                reading(row.label, row.value, "wheel.\(row.id)")
            }
            PuzzlePanelRow {
                ForEach(mirror.wheels) { (row: GradientLocksmithWheelRow) in wheelButton(row) }
            }
            Text(mirror.pickedText)
                .accessibilityIdentifier(GradientLocksmithPresenter.identifier("picked"))
            PuzzlePanelRow {
                button("Turn left", "turn-left") { turnAction(-1) }
                button("Turn right", "turn-right") { turnAction(1) }
            }
            ForEach(mirror.pins) { (row: GradientLocksmithPinRow) in
                reading(row.label, row.value, "pin.\(row.id)")
            }
        }
    }

    /// The picker button of wheel `row`: identifier "gl.choose.w", label "Choose Wheel <w + 1>" ("Wheel <w + 1>,
    /// chosen" once chosen), title "Wheel <w + 1>" ("✓" appended once chosen).
    private func wheelButton(_ row: GradientLocksmithWheelRow) -> some View {
        let chosen: Bool = mirror.pickedWheel == row.id
        let title: String = row.label + (chosen ? " \u{2713}" : "")
        return button(chosen ? "\(row.label), chosen" : "Choose \(row.label)", "choose.\(row.id)", title: title) {
            pickWheel(row.id)
        }
    }

    /// A reading element: the visible "label: value" with the VoiceOver label and value, identifier "gl.<name>".
    private func reading(_ label: String, _ value: String, _ name: String) -> some View {
        Text("\(label): \(value)")
            .accessibilityLabel(label)
            .accessibilityValue(value)
            .accessibilityIdentifier(GradientLocksmithPresenter.identifier(name))
    }

    /// The shared `PuzzlePanelButton` with accessibility label `label`, identifier "gl.<name>" and visible `title`
    /// (the label when nil).
    private func button(_ label: String, _ name: String, title: String? = nil,
                        action: @escaping () -> Void) -> some View {
        PuzzlePanelButton(label, identifier: GradientLocksmithPresenter.identifier(name), title: title,
                          action: action)
    }
}
#endif
