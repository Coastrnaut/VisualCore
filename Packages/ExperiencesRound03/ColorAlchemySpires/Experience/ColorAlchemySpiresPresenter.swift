// ColorAlchemySpiresPresenter — feature R03-G05-10 (T-R03G0510-012, FR-R03G0510-002, 004, research R7 and R9;
// contract specs/r03-g05-10-implementation-lock-and-device-read/contracts/api.md). The adapter of Color Alchemy Spires
// to the shared experience host, on the pattern of Harmonic Archipelago's presenter (R03-G04-10) but written on the
// shared presenter pieces only: R03-G04-10's `TierSnapshotCache`, `PuzzleCoreParts`, `PuzzleSummaryText`,
// `WarmProgramSet`, `LitEffectSlot`, `PuzzleStatusMirror`, `PuzzlePanelScaffold`, `PuzzleMessenger`, `PuzzleHintSearch`
// and `GuideAcknowledgement`, and this gate's lifts: P6 (`levelNumber`, `isSolved`, `probeValues`, `hintKey`,
// `QualityTierReading.drawTier`), P7 (`GuideTutorialSteps.advance`, `PuzzleHintSearch.requestNext`,
// `PuzzleGuideText.show`), P8 (`CueLog`) and `PuzzleStatusMirror.fill`. It adds no rule, look or shader: it routes the
// R03-G05-04 … 09 pieces.
//
// Drawing: the shown play is the open level's play, or the watched copy while watching. The presenter keeps a
// `SpireSceneSnapshot` of the shown level at the shown stacks (the carry preview of the active interaction applied,
// `ColorAlchemySpiresInteraction.previewStacks`) and tier `core.drawTier`, in a `TierSnapshotCache` whose key is the
// level and the stacks: the carry decides the stacks and the selection and armed kind are uniforms, so a key that
// differs only in them compiles nothing (the slot's drawn key holds all of level, stacks, carry, selection, armed kind
// and tier). One snapshot is kept per tier and the scene cache is made again when the shown level changes. That
// snapshot feeds the picking of both interactions and the panel's input view. The frame is drawn by
// `ColorAlchemySpiresLitDrawing` inside the shared `EffectScene` (`effectScene(level:stacks:look:reduceFlashing:)`)
// held by a `LitEffectSlot` (`requiresLitFrame` true, as Archipelago): the lit drawing owns its own scene cache, so
// changed stacks are handed over with `update(stacks:)` (only changed parts are coded and rebuilt), a changed tier
// with `apply(_:reduceFlashing:to:)` (look, uniforms and the glow graph), and a changed level makes a new effect scene
// (the drawing is bound to one level). The camera is the canvas interaction's bounded orbit; the selected cell or beam
// and the armed tray kind are highlighted (`SpireInputSettings.standard.highlightGain`); the clues follow
// `GuideComfort`; the beat is the frame index, held at 0 under Reduce Motion (`SpireComfortMapping.beat` and
// `setReduceMotion`); a solve celebrates through the shared `GuideCelebrationClock`.
//
// Lifecycle: `setup` compiles the nine lit programs (`ColorAlchemySpiresShaders.programOrder`: the backdrop, spire,
// rock and beam classes, their highlight variants and the two beam clue variants) through the registry's program cache
// with a `WarmProgramSet`, so the first frame finds them cached, and sets the effect scene up again (or makes it, when
// a snapshot is already known: the shell describes the prepared core before the host exists). A lit program that fails
// is the lit drawing's own fail-closed fallback (research R9): it hands drawing to `ColorAlchemySpiresGeometryDrawing`
// (the unlit R03-G05-04 picture) and no probe is declared then; the guide notes it while clues are on
// (`SpireComfortMapping.notice`). Tests force it through the drawing's seams (``drawing`` → `failAfterBuildsForTesting`
// or `failSetupForTesting`), as Archipelago's presenter tests do. `teardown` tears the effect scene down (every buffer,
// program and target, the fallback's too), releases the warmed programs and drops the drawing; the next `setup` or
// frame builds it again. `shedCaches` (the memory warning) releases the drawing's GPU objects (rebuilt from its CPU
// state on the next frame), drops the kept snapshots of every other tier and the scene cache. A scene compile error
// propagates from `draw` (the shell's failure view).
//
// Input: canvas touches go to the presenter's `ColorAlchemySpiresInteraction` (a value, held as a `var`; picking with
// the kept snapshot and the view size); the panel holds `ColorAlchemySpiresInputView` (hardware keys, VoiceOver and
// Switch Control plinths, tray kinds and beams) in a shared `SingleViewHost` ("cas.input.host"), with its own
// interaction of the same level. Every action either produces is sent through the `ExperienceActionPort` (the engine
// supplies the tick); a rule refusal of a play action is turned into feedback by
// `ColorAlchemySpiresInteraction.rejected(_:action:state:)` with the refusal of a copy of the refused play, other
// refusals into words. The latest source to select, arm or carry owns the highlight and the carry preview. Both
// interactions are made again when the shown level changes.
//
// Panel: the shared `PuzzlePanelScaffold` (identifiers "cas.…": level, moves, status, message, the shared Undo, Redo,
// Restart, Check ("cas.commit"), Hint, level, watching and settings buttons) with Spires' rows: per cell its reading
// ("cas.cell.c", `ColorAlchemySpiresInputMap.controls`), the plinth picker (one button per plinth, "cas.plinth.c", one
// line per grid row), the kind picker (one button per tray kind, "cas.kind.k"; labelled buttons, no segmented picker),
// the chosen pair ("cas.picked"), Place ("cas.place": `spire.place [c, k]` of the chosen plinth and kind) and Lift
// ("cas.lift": `spire.lift [c]` of the chosen plinth), then per beam its reading ("cas.beam.b"). Then the guide view
// ("cas.guide", feedback sentence first, the clue-fallback note), the input host and the level list ("cas.levels").
// The picker's choice follows the interactions too: a plinth an interaction selects and a kind it arms become the
// chosen ones, so Place and Lift act on what was chosen last by any source. Hints are the core's ladder (`hint.next`);
// the hint sentence of the ladder's level is searched off the main actor.
//
// Words: the summary (`PuzzleSummaryText`, prefix "Color Alchemy Spires.") reads every cell
// (`ColorAlchemySpiresInputMap.cellReading`: stack, free places, clashes and beam passages), every tray kind (label and
// count) and every beam (`beamReading`: arrival, target, holds or differs), then the moves, the outcome and
// `SpireGuideFeedback.sentence`.
//
// Probes (FR-R03G0510-004): `ColorAlchemySpiresFrameProbes.frameProbes` of the Scene target (backdrop-top-left and
// backdrop-bottom-left, `dark`): the lit drawing clears black and its backdrop is dark at every tier. None before a
// frame of the lit drawing has been drawn or while it falls back (`LitEffectSlot.probesAllowed`). `probeValues(_:)`
// gives the core's state for tests as the pairs `level` → "cas-001", `solved` → "false".
//
// No purchase, store, network or clock-driven rule: only presentation reads the event clock (the gesture timeouts).
#if os(iOS)
import ColorAlchemySpiresCore
import ColorAlchemySpiresScene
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

/// One cell row of the panel: the cell's index, its reading and, for a plinth, its place on the grid.
struct ColorAlchemySpiresCellRow: Equatable, Identifiable {
    /// The cell index, 0 … cells − 1 (row-major).
    let id: Int
    /// The spoken label, for example "Plinth row 1 column 2".
    let label: String
    /// The VoiceOver value, for example "kind 1; 2 free".
    let value: String
    /// Whether the cell is a plinth (it then has a picker button).
    let plinth: Bool
    /// Whether the plinth holds a disc to lift.
    let canLift: Bool
    /// The grid row, from 0.
    let row: Int
    /// The grid column, from 0.
    let column: Int
}

/// One tray kind row of the panel: the kind's index and its reading.
struct ColorAlchemySpiresKindRow: Equatable, Identifiable {
    /// The tray kind, 0 … kinds − 1.
    let id: Int
    /// The spoken label, for example "Kind 1, 3 sides, turns hue by 2".
    let label: String
    /// The VoiceOver value, for example "3 left" or "3 left, armed".
    let value: String
}

/// One beam row of the panel: the beam's index and its reading.
struct ColorAlchemySpiresBeamRow: Equatable, Identifiable {
    /// The beam index, 0 … beams − 1.
    let id: Int
    /// The spoken label, for example "Beam 1, row 1 west to east, level 1".
    let label: String
    /// The VoiceOver value, for example "arrives hue 4, needs hue 7, differs".
    let value: String
}

/// One grid row of plinth picker buttons.
struct ColorAlchemySpiresPlinthLine: Equatable, Identifiable {
    /// The grid row, from 0.
    let id: Int
    /// The plinths of the row, in column order.
    let cells: [ColorAlchemySpiresCellRow]
}

/// What the controls show: the shared status lines plus Spires' cell, kind and beam rows and the picker's choice.
@MainActor
@Observable
final class ColorAlchemySpiresMirror {
    /// The shared status the panel scaffold reads (level, moves, status, message, watching, settings, summary).
    let status: PuzzleStatusMirror = PuzzleStatusMirror()
    /// The cell rows of the shown level, in level order.
    var cells: [ColorAlchemySpiresCellRow] = []
    /// The tray kind rows of the shown level, in tray order.
    var kinds: [ColorAlchemySpiresKindRow] = []
    /// The beam rows of the shown level, in level order.
    var beams: [ColorAlchemySpiresBeamRow] = []
    /// The plinth chosen for Place and Lift, nil without one.
    var pickedPlinth: Int?
    /// The tray kind chosen for Place, nil without one.
    var pickedKind: Int?
    /// The words of the choice, for example "Plinth row 1 column 2, kind 1" ("Nothing chosen" without one).
    var pickedText: String = "Nothing chosen"

    /// The plinth rows grouped by grid row, rows in order (the picker's lines). Cost: O(cells).
    var plinthLines: [ColorAlchemySpiresPlinthLine] {
        var lines: [ColorAlchemySpiresPlinthLine] = []
        for cell in cells where cell.plinth {
            if let last = lines.last, last.id == cell.row {
                lines[lines.count - 1] = ColorAlchemySpiresPlinthLine(id: last.id, cells: last.cells + [cell])
            } else {
                lines.append(ColorAlchemySpiresPlinthLine(id: cell.row, cells: [cell]))
            }
        }
        return lines
    }
}

/// The part of a drawn scene that decides its meshes: the shown level and the shown stacks.
struct ColorAlchemySpiresMeshKey: Hashable {
    /// The level id.
    let levelID: String
    /// The stacks drawn (the carry preview applied).
    let stacks: SpireStacks
}

/// The key of a drawn scene: the shown level and stacks, the carry, the selection, the armed kind and the tier.
struct ColorAlchemySpiresSnapshotKey: Equatable {
    /// The level id.
    let levelID: String
    /// The stacks drawn (the carry preview applied).
    let stacks: SpireStacks
    /// The carry in progress, nil without one (it decided `stacks`).
    let carry: SpireCarry?
    /// The cell or beam highlighted (a uniform only), nil without one.
    let selection: SpireSelection?
    /// The armed tray kind highlighted (a uniform only), nil without one.
    let armed: Int?
    /// The quality tier, 0 … 3.
    let tier: Int

    /// The key without the carry, the selection, the armed kind and the tier: the part that decides the meshes of one
    /// tier.
    var meshKey: ColorAlchemySpiresMeshKey {
        ColorAlchemySpiresMeshKey(levelID: levelID, stacks: stacks)
    }
}

/// The presenter of Color Alchemy Spires (see the file header): the lit drawing with its unlit fallback, the input
/// view, the guide and the level list over a `ColorAlchemySpiresExperienceCore`.
///
/// Cost: a frame draws the lit scene (one draw per part plus the backdrop) and compiles a snapshot only when the shown
/// level, stacks or tier changed; a description is O(cells · heights + beams · line length). Deterministic apart from
/// the event clock of the gesture timeouts and when an off-main hint search finishes.
@MainActor
public final class ColorAlchemySpiresPresenter: ExperiencePresenter {
    /// The pure core this presenter draws.
    public typealias Core = ColorAlchemySpiresExperienceCore

    /// Who draws the highlight: the interaction that last selected, armed or carried, or the panel's picker.
    enum HighlightOwner: Equatable {
        /// The active interaction's selection and armed kind.
        case interaction
        /// The picker's chosen plinth and kind.
        case picker
    }

    /// The most cue presentations kept in ``cueLog``.
    nonisolated static let cueLogLimit: Int = 64
    /// The level count, 100.
    nonisolated static let levelCount: Int = ColorAlchemySpiresExperienceCore.levelNumbers.upperBound
    /// The prefix of every panel identifier: "cas." (the guide's "cas.guide…" and the list's "cas.levels…" share it).
    nonisolated static let identifierPrefix: String = "cas."
    /// The identifier of the input view's holder.
    static let inputHostIdentifier: String = "cas.input.host"
    /// The summary's first words.
    nonisolated static let summaryPrefix: String = "Color Alchemy Spires."
    /// The play move controls (the tutorial's first step).
    nonisolated static let moveControls: Set<String> = ["spire.place", "spire.lift"]
    /// The tutorial's two levels.
    nonisolated static let tutorialLevels: (first: String, second: String) = ("cas-001", "cas-002")
    /// The words when Place is pressed without a chosen plinth and kind.
    nonisolated static let chooseBothText: String = "Choose a plinth and a kind first."
    /// The words when Lift is pressed without a chosen plinth.
    nonisolated static let choosePlinthText: String = "Choose a plinth first."

    /// Whether Reduce Motion is on.
    let reduceMotion: Bool
    /// Whether Reduce Flashing is on.
    let reduceFlashing: Bool
    /// What the controls show.
    let mirror: ColorAlchemySpiresMirror = ColorAlchemySpiresMirror()
    /// The guide panel (tutorial, idea card, feedback, note; "cas.guide").
    let guideView: ColorAlchemySpiresGuideView = ColorAlchemySpiresGuideView()
    /// The level list ("cas.levels").
    let levelListView: ColorAlchemySpiresLevelListView =
        ColorAlchemySpiresLevelListView(list: SpireLevelList(progress: .fresh), progress: .fresh)
    /// The holder of the panel's input view ("cas.input.host"), swapped per level; the old view's gesture is
    /// cancelled.
    let inputHost: SingleViewHost = SingleViewHost(identifier: ColorAlchemySpiresPresenter.inputHostIdentifier)
    /// The effect scene around the lit drawing with what it was drawn with (shared, L8).
    let slot: LitEffectSlot<EffectScene, ColorAlchemySpiresLitDrawing, ColorAlchemySpiresSnapshotKey> =
        LitEffectSlot(requiresLitFrame: true, lit: { (scene: EffectScene) -> ColorAlchemySpiresLitDrawing? in
            ColorAlchemySpiresLitDrawing.litDrawing(of: scene)
        })
    /// The system flags read for the clues (tests replace it).
    var systemFlags: @MainActor () -> GuideSystemFlags = {
        GuideSystemFlags(differentiateWithoutColor: UIAccessibility.shouldDifferentiateWithoutColor)
    }
    /// The event clock of the gesture timeouts, the `UITouch.timestamp` clock (tests replace it).
    var eventClock: @MainActor () -> Double = { ProcessInfo.processInfo.systemUptime }

    /// The canvas interaction of the shown level (a value, mutated in place); nil before the first core.
    private(set) var canvas: ColorAlchemySpiresInteraction?
    /// The level id the interactions belong to.
    private(set) var interactionLevelID: String?
    /// The source that last selected, armed or carried.
    private(set) var activeSource: PuzzleInputSource = .canvas
    /// Who draws the highlight.
    private(set) var highlightOwner: HighlightOwner = .interaction
    /// The latest core seen.
    private(set) var latestCore: ColorAlchemySpiresExperienceCore?
    /// The last canvas size in points (the aspect a new canvas interaction is framed for); nil before a touch.
    private var canvasSize: Vec2?
    /// The kept snapshot per tier, keyed by level and stacks (shared, L4).
    private var scenes: TierSnapshotCache<ColorAlchemySpiresMeshKey, SpireSceneSnapshot> = TierSnapshotCache()
    /// The scene cache of ``cacheLevelID``; nil before the first compile and after `shedCaches`.
    private var sceneCache: SpireSceneCache?
    /// The level the scene cache belongs to.
    private var cacheLevelID: String?
    /// The snapshot shown now (picking and the input view).
    private(set) var currentSnapshot: SpireSceneSnapshot?
    /// The level of ``currentSnapshot``.
    private(set) var currentLevel: ColorAlchemySpiresLevel?
    /// The stacks of ``currentSnapshot`` (the carry preview applied).
    private(set) var currentStacks: SpireStacks?
    /// The key of ``currentSnapshot`` with the shown carry, selection and armed kind.
    private(set) var currentKey: ColorAlchemySpiresSnapshotKey?
    /// The level the effect scene's lit drawing was made for.
    private var drawnLevelID: String?
    /// The programs compiled in `setup`, released in `teardown` (shared, L7).
    private var warm: WarmProgramSet = WarmProgramSet()
    /// The port of the controls (set by `makeControls`, `send` and `pointer`).
    private weak var port: ExperienceActionPort?
    /// The tutorial step shown (0 place, 1 check, 2 lift, 3 free, 4 done).
    private(set) var tutorialStep: Int = 0
    /// Levels whose idea card was acknowledged.
    private var dismissedCards: Set<String> = []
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
    private var cues: CueLog<GuideCuePresentation> = CueLog(limit: ColorAlchemySpiresPresenter.cueLogLimit)
    /// The presentations of the refusal cues, oldest first (tests and diagnostics).
    var cueLog: [GuideCuePresentation] { cues.entries }
    /// The progress the level list shows.
    private var listedProgress: SpireProgress = .fresh

    /// A presenter with the given accessibility settings.
    init(reduceMotion: Bool, reduceFlashing: Bool) {
        self.reduceMotion = reduceMotion
        self.reduceFlashing = reduceFlashing
        guideView.onAcknowledge = { [weak self] in self?.acknowledge() }
        guideView.onHint = { [weak self] in self?.requestHint() }
        levelListView.onOpen = { [weak self] (id: String) in
            guard let self, let port = self.port, let number = Core.levelNumber(of: id) else { return }
            self.send("level.open", [Double(number)], port: port)
        }
        levelListView.onRefused = { [weak self] refusal in
            self?.say(refusal.text)
        }
    }

    // MARK: Values read from the core

    /// The tier drawn: the core's, clamped to the look table (`QualityTierReading.drawTier`, P6).
    static func drawTier(_ core: ColorAlchemySpiresExperienceCore) -> Int {
        core.drawTier(lookCount: SpireLookTable.standard.tiers.count)
    }

    /// The core's state for tests: `level` → the open level id, `solved` → "true" while the open play is solved.
    static func probeValues(_ core: ColorAlchemySpiresExperienceCore) -> [String: String] {
        core.probeValues
    }

    /// The control and values of a play action of an interaction (the engine supplies the tick).
    nonisolated static func control(for move: ColorAlchemySpiresAction) -> (control: String, values: [Double]) {
        switch move {
        case .place(let cell, let kind, _): ("spire.place", [Double(cell), Double(kind)])
        case .lift(let cell, _): ("spire.lift", [Double(cell)])
        case .undo: ("play.undo", [])
        case .redo: ("play.redo", [])
        case .restart: ("play.restart", [])
        case .commit: ("play.commit", [])
        }
    }

    /// The panel identifier of element `name`: "cas." and the name.
    nonisolated static func identifier(_ name: String) -> String {
        identifierPrefix + name
    }

    /// The nine lit programs in draw order (`ColorAlchemySpiresShaders.programOrder`), named by their fragment, for
    /// the shared `WarmProgramSet`.
    static func programSources() -> [(name: String, source: () throws -> LitProgramSource)] {
        ColorAlchemySpiresShaders.programOrder.map { (classIndex: Int) in
            (name: ColorAlchemySpiresShaders.fragmentName(program: classIndex),
             source: { ColorAlchemySpiresShaders.programSource(classIndex: classIndex) })
        }
    }

    // MARK: Scene

    /// The snapshot of `level` at `stacks` and `tier`: the kept one of that tier when its key matches, else a cache
    /// snapshot (the cache is made again for another level).
    private func compiled(_ level: ColorAlchemySpiresLevel, stacks: SpireStacks,
                          tier: Int) throws -> SpireSceneSnapshot {
        let key: ColorAlchemySpiresMeshKey = ColorAlchemySpiresMeshKey(levelID: level.id, stacks: stacks)
        return try scenes.value(key: key, tier: tier) {
            var cache: SpireSceneCache = (cacheLevelID == level.id ? sceneCache : nil) ?? SpireSceneCache(level: level)
            // Released while the local copy mutates, so the cache's dictionaries are not copied.
            sceneCache = nil
            defer {
                sceneCache = cache
                cacheLevelID = level.id
            }
            return try cache.snapshot(stacks: stacks, tier: tier)
        }
    }

    /// Scene compilations since creation (tests: a frame without a change compiles nothing).
    var compileCount: Int { scenes.compileCount }

    /// The panel's input view shown, nil before the first level.
    private var inputView: ColorAlchemySpiresInputView? { inputHost.shown as? ColorAlchemySpiresInputView }

    /// The interaction that last selected, armed or carried: the panel's input view's or the canvas'.
    private var activeInteraction: ColorAlchemySpiresInteraction? {
        if activeSource == .panel, let interaction = inputView?.interaction { return interaction }
        return canvas
    }

    /// The highlight shown: the picker's plinth and kind or the active interaction's selection and armed kind; none
    /// while watching.
    private func shownHighlight(watching: Bool) -> (selection: SpireSelection?, armed: Int?) {
        guard !watching else { return (nil, nil) }
        switch highlightOwner {
        case .picker:
            return (mirror.pickedPlinth.map { SpireSelection.cell($0) }, mirror.pickedKind)
        case .interaction:
            return (activeInteraction?.selection, activeInteraction?.armed)
        }
    }

    /// The aspect a new canvas interaction is framed for: the last canvas size's, else 1.
    private var canvasAspect: Double {
        guard let size = canvasSize, size.x > 0, size.y > 0, size.x.isFinite, size.y.isFinite else { return 1 }
        return size.x / size.y
    }

    /// Brings the interactions, the shown snapshot and the input view in line with `core`: new interactions (and an
    /// empty choice) when the shown level changed, then the snapshot at the shown stacks (compiled only when its mesh
    /// key changed).
    @discardableResult
    private func refreshScene(_ core: ColorAlchemySpiresExperienceCore) throws -> SpireSceneSnapshot {
        let shown = core.shown
        let tier: Int = Self.drawTier(core)
        if interactionLevelID != shown.level.id || canvas == nil {
            let base: SpireSceneSnapshot = try compiled(shown.level, stacks: shown.state.stacks, tier: tier)
            canvas = ColorAlchemySpiresInteraction(level: shown.level, snapshot: base, aspect: canvasAspect)
            // Set before the swap, so nothing the old view still delivers makes the interactions again.
            interactionLevelID = shown.level.id
            let view: ColorAlchemySpiresInputView = ColorAlchemySpiresInputView()
            view.onOutput = { [weak self] (output: SpireInteractionOutput) in
                self?.deliver(output, from: .panel)
            }
            inputHost.install(view, cancel: { (old: UIView) in
                guard let old = old as? ColorAlchemySpiresInputView else { return }
                // The old view's cancel belongs to the level left: it is not delivered.
                old.onOutput = nil
                old.cancelGesture()
            })
            activeSource = .canvas
            highlightOwner = .interaction
            mirror.pickedPlinth = nil
            mirror.pickedKind = nil
            slot.drawnOrbit = nil
        }
        let carry: SpireCarry? = shown.watching ? nil : activeInteraction?.carry
        let stacks: SpireStacks = shown.watching ? shown.state.stacks
            : (activeInteraction?.previewStacks(shown.state) ?? shown.state.stacks)
        let snapshot: SpireSceneSnapshot = try compiled(shown.level, stacks: stacks, tier: tier)
        let highlight = shownHighlight(watching: shown.watching)
        currentSnapshot = snapshot
        currentLevel = shown.level
        currentStacks = stacks
        currentKey = ColorAlchemySpiresSnapshotKey(levelID: shown.level.id, stacks: stacks, carry: carry,
                                                   selection: highlight.selection, armed: highlight.armed, tier: tier)
        inputView?.update(level: shown.level, snapshot: snapshot, state: shown.state, tick: shown.state.lastTick)
        return snapshot
    }

    /// The comfort settings of `settings` under this presenter's switches and the system flags.
    private func comfort(_ settings: GuideSettings) -> GuideComfort {
        GuideComfort(settings: settings, reduceMotion: reduceMotion, reduceFlashing: reduceFlashing,
                     system: systemFlags())
    }

    // MARK: ExperiencePresenter: GPU

    /// Compiles the nine lit programs through the registry's cache and sets the effect scene up again, or makes it
    /// when a snapshot is already known. A program that fails is recorded in ``warmFailure``; the lit drawing then
    /// takes its unlit fallback on the first frame.
    ///
    /// Cost: nine program compiles on a cold registry (cache hits otherwise) plus the effect scene's setup.
    public func setup(_ context: RenderContext) throws {
        warm.warm(Self.programSources(), registry: context.resources)
        if try !slot.setUpAgain(context), let level = currentLevel, let stacks = currentStacks,
           let core = latestCore {
            _ = try makeEffect(level: level, stacks: stacks, tier: Self.drawTier(core), context: context)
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

    /// The effect scene around a new lit drawing of `level` at `stacks` and `tier`'s look, set up on `context`.
    private func makeEffect(level: ColorAlchemySpiresLevel, stacks: SpireStacks, tier: Int,
                            context: RenderContext) throws -> EffectScene {
        let look: SpireLook = SpireLookTable.standard.tiers[tier]
        let made: EffectScene = try slot.install(key: currentKey, tier: tier, context: context) {
            ColorAlchemySpiresLitDrawing.effectScene(level: level, stacks: stacks, look: look,
                                                     reduceFlashing: reduceFlashing)
        }
        drawnLevelID = level.id
        return made
    }

    /// The effect scene around the lit drawing, nil before setup and after teardown.
    var effect: EffectScene? { slot.effect }

    /// The lit drawing inside the effect scene, nil without one (tests force the fallback through its seams).
    var drawing: ColorAlchemySpiresLitDrawing? { slot.drawing }

    /// Whether a frame of the lit drawing (not its fallback) has been drawn since the effect scene was made.
    var litFrameDrawn: Bool { slot.litFrameDrawn }

    /// Draws the shown play of `core` at the core's tier (see the file header).
    ///
    /// Cost: one lit frame; a snapshot compile only when the shown level, stacks or tier changed.
    public func draw(_ core: ColorAlchemySpiresExperienceCore, tier: Int, context: RenderContext,
                     frame: FrameInfo) throws {
        follow(core)
        try refreshScene(core)
        let drawTier: Int = Self.drawTier(core)
        let shown = core.shown
        let stacks: SpireStacks = currentStacks ?? shown.state.stacks
        if slot.effect != nil, drawnLevelID != shown.level.id {
            // The lit drawing is bound to one level: another level gets a new effect scene.
            slot.teardown(context)
            drawnLevelID = nil
        }
        let scene: EffectScene = try slot.effect ?? makeEffect(level: shown.level, stacks: stacks, tier: drawTier,
                                                               context: context)
        guard let lit = slot.drawing else { return }
        if slot.drawnKey?.meshKey != currentKey?.meshKey {
            lit.update(stacks: stacks)
        }
        slot.drawnKey = currentKey
        if slot.drawnTier != drawTier {
            ColorAlchemySpiresLitDrawing.apply(SpireLookTable.standard.tiers[drawTier], reduceFlashing: reduceFlashing,
                                               to: scene)
            slot.drawnTier = drawTier
        }
        if let canvas, slot.drawnOrbit != canvas.orbit {
            lit.camera = canvas.camera
            slot.drawnOrbit = canvas.orbit
        }
        let guide: GuideComfort = comfort(core.settings)
        lit.setReduceMotion(guide.reduceMotion)
        let highlight = shownHighlight(watching: shown.watching)
        lit.setHighlight(highlight.selection, armed: highlight.armed, gain: SpireInputSettings.standard.highlightGain)
        lit.setClues(guide.clues)
        lit.setBeat(SpireComfortMapping.beat(frame.index, comfort: guide))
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
    private func celebrationFactor(_ state: ColorAlchemySpiresState, time: Double) -> Double {
        celebration.factor(solved: Core.isSolved(state), fingerprint: state.fingerprint, time: time,
                           reduced: reduceMotion || reduceFlashing)
    }

    /// Advances both interactions' gesture timeouts to the event clock; a canvas output is delivered when it carries
    /// anything or changed the selection, the armed kind or the carry.
    private func advanceGestureClocks() {
        let now: Double = eventClock()
        guard now.isFinite else { return }
        inputView?.time(now: now)
        guard let before = canvas, let output = canvas?.time(now: now) else { return }
        if !Self.isQuiet(output) || output.selection != before.selection || output.armed != before.armed
            || output.carry != before.carry {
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
        sceneCache = nil
        cacheLevelID = nil
    }

    /// The probes of a drawn frame: `ColorAlchemySpiresFrameProbes.frameProbes` (the two left backdrop corners,
    /// `dark`); none before a frame of the lit drawing has been drawn or while it falls back to the unlit picture.
    /// They do not depend on pixels read back or on the core.
    ///
    /// Cost: O(1).
    public func probes(_ core: ColorAlchemySpiresExperienceCore) -> [FrameProbe] {
        guard slot.probesAllowed else { return [] }
        return ColorAlchemySpiresFrameProbes.frameProbes
    }

    // MARK: State in words

    /// Takes `core` in: the level list, the tutorial step and the hint follow it.
    private func follow(_ core: ColorAlchemySpiresExperienceCore) {
        latestCore = core
        tutorialStep = max(tutorialStep, core.progress.tutorialStep)
        if listedProgress != core.progress {
            listedProgress = core.progress
            levelListView.update(SpireLevelList(progress: core.progress), progress: core.progress)
        }
        hint.follow(current: core.hintKey)
    }

    /// The VoiceOver controls of the shown play (`ColorAlchemySpiresInputMap.controls`: every cell, then every tray
    /// kind, then every beam), with the highlighted armed kind.
    private func controls(_ core: ColorAlchemySpiresExperienceCore) -> [ObjectControl] {
        let shown = core.shown
        let armed: Int? = shownHighlight(watching: shown.watching).armed
        return ColorAlchemySpiresInputMap.controls(level: shown.level, state: shown.state, armed: armed)
    }

    /// The cell, kind and beam rows of `controls` for `level`: cell controls (id c), tray kind buttons (id 300 + k)
    /// and beam elements (id 100 + b).
    static func rows(_ controls: [ObjectControl], level: ColorAlchemySpiresLevel)
        -> (cells: [ColorAlchemySpiresCellRow], kinds: [ColorAlchemySpiresKindRow],
            beams: [ColorAlchemySpiresBeamRow]) {
        var cells: [ColorAlchemySpiresCellRow] = []
        var kinds: [ColorAlchemySpiresKindRow] = []
        var beams: [ColorAlchemySpiresBeamRow] = []
        let trayBase: Int = ColorAlchemySpiresPicking.trayElementBase
        let beamBase: Int = ColorAlchemySpiresPicking.beamBase
        for control in controls {
            let id: Int = control.id
            if id >= 0, id < level.cells.count {
                cells.append(ColorAlchemySpiresCellRow(
                    id: id, label: control.label, value: control.value, plinth: level.cells[id].kind == .plinth,
                    canLift: control.actions.contains(ColorAlchemySpiresInputMap.liftAction),
                    row: level.grid.row(of: id), column: level.grid.column(of: id)))
            } else if id >= trayBase, id - trayBase < level.tray.count {
                kinds.append(ColorAlchemySpiresKindRow(id: id - trayBase, label: control.label, value: control.value))
            } else if id >= beamBase, id - beamBase < level.beams.count {
                beams.append(ColorAlchemySpiresBeamRow(id: id - beamBase, label: control.label, value: control.value))
            }
        }
        return (cells, kinds, beams)
    }

    /// `reading` without its "label: " head (the value part of `cellReading` and `beamReading`); the whole reading
    /// when it does not start so.
    nonisolated static func value(of reading: String, label: String) -> String {
        let head: String = label + ": "
        return reading.hasPrefix(head) ? String(reading.dropFirst(head.count)) : reading
    }

    /// The summary readings of `state` on `level`: every cell (`ColorAlchemySpiresInputMap.cellReading`), every tray
    /// kind (label and count) and every beam (`beamReading`), in level order.
    nonisolated static func readings(level: ColorAlchemySpiresLevel,
                                     state: ColorAlchemySpiresState) -> [(label: String, value: String)] {
        var list: [(label: String, value: String)] = []
        for cell in level.cells.indices {
            let label: String = ColorAlchemySpiresInputMap.cellLabel(cell, level: level)
            let reading: String = ColorAlchemySpiresInputMap.cellReading(cell, level: level, stacks: state.stacks)
            list.append((label: label, value: value(of: reading, label: label)))
        }
        for kind in level.tray.indices {
            list.append((label: ColorAlchemySpiresInputMap.kindLabel(kind, level: level),
                         value: ColorAlchemySpiresInputMap.kindValue(kind, level: level, state: state, armed: nil)))
        }
        for beam in level.beams.indices {
            let label: String = ColorAlchemySpiresInputMap.beamLabel(beam, level: level)
            let reading: String = ColorAlchemySpiresInputMap.beamReading(beam, level: level, stacks: state.stacks)
            list.append((label: label, value: value(of: reading, label: label)))
        }
        return list
    }

    /// The state in words (`PuzzleSummaryText`, prefix "Color Alchemy Spires."): the level, watching, every cell's,
    /// tray kind's and beam's reading, the moves, the outcome and the status sentence, then the tutorial instruction,
    /// the hint and the last message. Also refreshes the panel and the guide.
    ///
    /// Cost: O(cells · heights + beams · line length).
    public func describe(_ core: ColorAlchemySpiresExperienceCore) -> String {
        follow(core)
        _ = try? refreshScene(core)
        let shown = core.shown
        let sentence: String? = SpireGuideFeedback.sentence(for: shown.state.status, level: shown.level,
                                                            stacks: shown.state.stacks)
        mirror.status.fill(core: core, levelCount: Self.levelCount, budget: shown.level.budget, sentence: sentence,
                           message: message)
        refreshRows(core, controls: controls(core))
        let instruction: String? = SpireTutorial.instruction(
            progress: SpireTutorial.restore(step: tutorialStep), levelID: core.levelID,
            enabled: core.settings.tutorial)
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
    private func showGuide(_ core: ColorAlchemySpiresExperienceCore) {
        let enabled: Bool = core.settings.tutorial
        let instruction: String? = SpireTutorial.instruction(
            progress: SpireTutorial.restore(step: tutorialStep), levelID: core.levelID, enabled: enabled)
        var card: String?
        if !dismissedCards.contains(core.levelID) {
            card = SpireTutorial.ideaCard(levelID: core.levelID, progress: core.progress, enabled: enabled)
        }
        let shown = core.shown
        let status: String? = SpireGuideFeedback.sentence(for: shown.state.status, level: shown.level,
                                                          stacks: shown.state.stacks)
        let note: String? = SpireComfortMapping.notice(comfort: comfort(core.settings),
                                                       fallbackActive: drawing?.fallbackReason != nil)
        PuzzleGuideText.show(on: guideView, tutorial: instruction, card: card, status: status, message: message,
                             hint: hintText, watch: core.watchText, hintLevel: core.hintLevel, note: note)
    }

    // MARK: Controls

    /// The panel: the shared scaffold (status lines and buttons, sent through ``send(_:_:port:explainPlayRefusal:)``)
    /// with the cell, picker, Place, Lift and beam rows, the guide, the input view and the level list, each UIKit view
    /// wrapped with the shared `HostedUIView`.
    ///
    /// Cost: O(1) to make; the view's body is O(cells + kinds + beams).
    public func makeControls(_ port: ExperienceActionPort) -> AnyView {
        self.port = port
        return AnyView(ColorAlchemySpiresControls(
            mirror: mirror, guideView: guideView, inputHost: inputHost, levelListView: levelListView,
            sendAction: { [weak self] (control: String, values: [Double]) in self?.send(control, values, port: port) },
            pickPlinth: { [weak self] (cell: Int) in self?.pickPlinth(cell) },
            pickKind: { [weak self] (kind: Int) in self?.pickKind(kind) },
            placeAction: { [weak self] in self?.placePicked() },
            liftAction: { [weak self] in self?.liftPicked() },
            hintAction: { [weak self] in self?.requestHint() }))
    }

    /// Canvas gestures place and lift discs.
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
    /// Cost: O(1) plus a pick on a touch-down or a carrying move.
    public func pointer(_ event: PointerEvent, viewSize: Vec2, port: ExperienceActionPort) {
        self.port = port
        canvasSize = viewSize
        guard let core = latestCore, let snapshot = currentSnapshot else { return }
        let state: ColorAlchemySpiresState = core.shown.state
        guard let output = canvas?.handle(event, viewport: viewSize, snapshot: snapshot, state: state,
                                          tick: state.lastTick) else { return }
        deliver(output, from: .canvas)
    }

    /// Forgets every touch in progress: nothing is sent and no carry stays.
    ///
    /// Cost: O(1) plus one snapshot refresh.
    public func cancelPointers() {
        _ = canvas?.cancel()
        inputView?.cancelGesture()
        if let core = latestCore { _ = try? refreshScene(core) }
    }

    /// Chooses plinth `cell` for Place and Lift (a picker button), which then owns the highlight, and announces its
    /// reading; a cell that is not a plinth of the shown play, or watching, changes nothing.
    func pickPlinth(_ cell: Int) {
        guard let core = latestCore, core.watchState == nil else { return }
        let level: ColorAlchemySpiresLevel = core.play.level
        guard cell >= 0, cell < level.cells.count, level.cells[cell].kind == .plinth else { return }
        mirror.pickedPlinth = cell
        highlightOwner = .picker
        refreshPicked(core)
        say(ColorAlchemySpiresInputMap.cellReading(cell, level: level, stacks: core.playState.stacks))
    }

    /// Chooses tray kind `kind` for Place (a picker button), which then owns the highlight, and announces its label
    /// and count; a kind outside the tray, or watching, changes nothing.
    func pickKind(_ kind: Int) {
        guard let core = latestCore, core.watchState == nil else { return }
        let level: ColorAlchemySpiresLevel = core.play.level
        guard kind >= 0, kind < level.tray.count else { return }
        mirror.pickedKind = kind
        highlightOwner = .picker
        refreshPicked(core)
        say(ColorAlchemySpiresInputMap.kindLabel(kind, level: level) + ": "
            + ColorAlchemySpiresInputMap.kindValue(kind, level: level, state: core.playState, armed: nil))
    }

    /// Place: `spire.place [c, k]` of the chosen plinth and kind, or the words asking for both.
    func placePicked() {
        guard let port else { return }
        guard let cell = mirror.pickedPlinth, let kind = mirror.pickedKind else {
            say(Self.chooseBothText)
            return
        }
        send("spire.place", [Double(cell), Double(kind)], port: port)
    }

    /// Lift: `spire.lift [c]` of the chosen plinth, or the words asking for one.
    func liftPicked() {
        guard let port else { return }
        guard let cell = mirror.pickedPlinth else {
            say(Self.choosePlinthText)
            return
        }
        send("spire.lift", [Double(cell)], port: port)
    }

    /// Whether `output` carries no action, camera change or feedback.
    private static func isQuiet(_ output: SpireInteractionOutput) -> Bool {
        output.actions.isEmpty && !output.cameraChanged && output.feedback.isEmpty
    }

    /// Handles one interaction output from `source`: the source becomes the active one (and owns the highlight) when
    /// it selects, arms or carries, a selected plinth and an armed kind become the picker's choice, every action is
    /// sent, every piece of feedback is shown.
    func deliver(_ output: SpireInteractionOutput, from source: PuzzleInputSource) {
        if output.selection != nil || output.armed != nil || output.carry != nil {
            activeSource = source
            highlightOwner = .interaction
        }
        if let core = latestCore, core.watchState == nil {
            let level: ColorAlchemySpiresLevel = core.play.level
            if case .cell(let cell)? = output.selection, cell >= 0, cell < level.cells.count,
               level.cells[cell].kind == .plinth {
                mirror.pickedPlinth = cell
            }
            if let armed = output.armed, armed >= 0, armed < level.tray.count { mirror.pickedKind = armed }
        }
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

    /// Refreshes the panel rows and the choice (a selection or a carry changes a reading without an accepted action,
    /// so the shell does not describe the core then).
    private func refreshRows(_ core: ColorAlchemySpiresExperienceCore, controls listed: [ObjectControl]) {
        let rows = Self.rows(listed, level: core.shown.level)
        if mirror.cells != rows.cells { mirror.cells = rows.cells }
        if mirror.kinds != rows.kinds { mirror.kinds = rows.kinds }
        if mirror.beams != rows.beams { mirror.beams = rows.beams }
        refreshPicked(core)
    }

    /// Refreshes the words of the choice: "<plinth label>, kind k", either part alone, or "Nothing chosen".
    private func refreshPicked(_ core: ColorAlchemySpiresExperienceCore) {
        let level: ColorAlchemySpiresLevel = core.play.level
        var parts: [String] = []
        if let cell = mirror.pickedPlinth { parts.append(ColorAlchemySpiresInputMap.cellLabel(cell, level: level)) }
        if let kind = mirror.pickedKind { parts.append("kind \(kind + 1)") }
        let text: String = parts.isEmpty ? "Nothing chosen" : parts.joined(separator: ", ")
        if mirror.pickedText != text { mirror.pickedText = text }
    }

    /// The interaction's feedback for a refused play action: the refused play is copied from the latest core and
    /// asked once more, which gives the typed refusal. Nil for a refusal that is not the play's.
    private func rejection(_ result: ActionResult, move: ColorAlchemySpiresAction,
                           source: PuzzleInputSource) -> [SpireFeedback]? {
        guard case .rejected(.rule(let code)) = result, let core = latestCore, core.watchState == nil,
              code.hasPrefix(SpireCodes.codePrefix + ".") else { return nil }
        var copy: ColorAlchemySpiresPlay = core.play
        guard case .failure(let refused) = copy.apply(move) else { return nil }
        let interaction: ColorAlchemySpiresInteraction? = source == .panel ? inputView?.interaction : canvas
        return interaction?.rejected(refused, action: move, state: core.playState).feedback
    }

    /// Shows the announcements of `feedback` and logs the cue presentations.
    private func present(_ feedback: [SpireFeedback]) {
        let settings: GuideSettings = latestCore?.settings ?? .standard
        for item in feedback {
            switch item {
            case .cue(let cue, cell: _, kind: _):
                cues.append(SpireComfortMapping.cue(cue, comfort: comfort(settings)))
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
            code: code, codes: SpireCodes.self, notPossible: SceneAnnouncements.notPossible,
            lockedText: { () -> String? in
                guard let core = latestCore, let number = Self.index(values.first),
                      case .failure(let refusal) = core.progress.open(Core.levelID(of: number)) else { return nil }
                return refusal.text
            })
        if let shared { return shared }
        // A play rule's refusal is announced by the interaction's feedback when it came from one; a panel button gets
        // the same words here.
        guard control.hasPrefix("spire.") || control.hasPrefix("play.") else { return SceneAnnouncements.notPossible }
        guard explainPlayRefusal else { return nil }
        let cell: Int? = control.hasPrefix("spire.") ? Self.index(values.first) : nil
        let kind: Int? = control == "spire.place" && values.count > 1 ? Self.index(values[1]) : nil
        return latestCore.map { (core: ColorAlchemySpiresExperienceCore) -> String in
            Self.playRefusalText(code, cell: cell, kind: kind, level: core.play.level, state: core.playState)
        }
    }

    /// The words of a play rule refusal code `r03-g05.<reason>` (`ColorAlchemySpiresInputMap.refusalText`, the
    /// level-ended text of the state for `levelEnded`, the shared "not possible" text for a reason without words or an
    /// unknown code); `cell` and `kind` are the action's, if any (dropped when outside the level).
    static func playRefusalText(_ code: String, cell: Int?, kind: Int?, level: ColorAlchemySpiresLevel,
                                state: ColorAlchemySpiresState) -> String {
        let raw: String = String(code.dropFirst(SpireCodes.codePrefix.count + 1))
        guard let reason = SpireRejectReason(rawValue: raw) else { return SceneAnnouncements.notPossible }
        if reason == .levelEnded { return ColorAlchemySpiresInputMap.levelEndedText(state.status) }
        let usedCell: Int? = cell.flatMap { $0 >= 0 && $0 < level.cells.count ? $0 : nil }
        let usedKind: Int? = kind.flatMap { $0 >= 0 && $0 < level.tray.count ? $0 : nil }
        return ColorAlchemySpiresInputMap.refusalText(reason, cell: usedCell, kind: usedKind, level: level)
            ?? SceneAnnouncements.notPossible
    }

    // MARK: Tutorial and hints

    /// The tutorial's events (`GuideTutorialSteps.advance`, P7): an accepted place or lift completes step 0; a solve
    /// of cas-001 step 1; a solve of cas-002 step 2.
    private func advanceTutorial(after control: String) {
        guard let core = latestCore else { return }
        tutorialStep = GuideTutorialSteps.advance(step: tutorialStep, control: control, moveControls: Self.moveControls,
                                                  solved: core.isSolved, levelID: core.levelID,
                                                  first: Self.tutorialLevels.first,
                                                  second: Self.tutorialLevels.second)
    }

    /// The guide's acknowledge button: hides the idea card shown, else acknowledges the tutorial's last step.
    func acknowledge() {
        guard let core = latestCore else { return }
        let card: String? = SpireTutorial.ideaCard(levelID: core.levelID, progress: core.progress,
                                                   enabled: core.settings.tutorial)
        switch GuideAcknowledgement.decide(cardShown: card != nil, cardDismissed: dismissedCards.contains(core.levelID),
                                           tutorialStep: tutorialStep) {
        case .dismissCard:
            dismissedCards.insert(core.levelID)
        case .finishTutorial:
            tutorialStep = GuideAcknowledgement.lastTutorialStep + 1
        case .nothing:
            say(SpireGuideFeedback.nothingToAcknowledge)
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
                         search: { (play: ColorAlchemySpiresPlay, ladderLevel: Int) -> String in
                             SpireGuideFeedback.hintSentence(
                                 SpireGuideFeedback.hint(level: play.level, play: play, ladderLevel: ladderLevel),
                                 level: play.level)
                         },
                         shown: { [weak self] in
                             guard let self, let core = self.latestCore else { return }
                             self.showGuide(core)
                         })
    }
}

/// The control panel of Color Alchemy Spires: the shared `PuzzlePanelScaffold` (status lines, the shared buttons and
/// the hosted views, identifiers "cas.<name>") with one reading per cell, the plinth and kind pickers, Place, Lift and
/// one reading per beam; labelled buttons only (no segmented picker).
struct ColorAlchemySpiresControls: View {
    /// What the panel shows.
    let mirror: ColorAlchemySpiresMirror
    /// The guide view.
    let guideView: ColorAlchemySpiresGuideView
    /// The holder of the input view.
    let inputHost: SingleViewHost
    /// The level list.
    let levelListView: ColorAlchemySpiresLevelListView
    /// Sends a control with its values through the presenter.
    let sendAction: (String, [Double]) -> Void
    /// Chooses a plinth through the presenter.
    let pickPlinth: (Int) -> Void
    /// Chooses a tray kind through the presenter.
    let pickKind: (Int) -> Void
    /// Places the chosen kind on the chosen plinth through the presenter.
    let placeAction: () -> Void
    /// Lifts the chosen plinth's top disc through the presenter.
    let liftAction: () -> Void
    /// Asks the presenter for the next hint.
    let hintAction: () -> Void

    /// The panel. The hosted views carry their own identifiers ("cas.guide", "cas.input.host", "cas.levels").
    var body: some View {
        PuzzlePanelScaffold(mirror: mirror.status, identifier: { ColorAlchemySpiresPresenter.identifier($0) },
                            hasHint: true, tagsHostedViews: false, levelCount: ColorAlchemySpiresPresenter.levelCount,
                            send: sendAction, hint: hintAction, guide: HostedUIView(guideView),
                            input: HostedUIView(inputHost), levels: HostedUIView(levelListView)) {
            ForEach(mirror.cells) { (row: ColorAlchemySpiresCellRow) in
                reading(row.label, row.value, "cell.\(row.id)")
            }
            ForEach(mirror.plinthLines) { (line: ColorAlchemySpiresPlinthLine) in
                PuzzlePanelRow {
                    ForEach(line.cells) { (cell: ColorAlchemySpiresCellRow) in plinthButton(cell) }
                }
            }
            PuzzlePanelRow {
                ForEach(mirror.kinds) { (kind: ColorAlchemySpiresKindRow) in kindButton(kind) }
            }
            Text(mirror.pickedText)
                .accessibilityIdentifier(ColorAlchemySpiresPresenter.identifier("picked"))
            PuzzlePanelRow {
                button("Place", "place", action: placeAction)
                button("Lift", "lift", action: liftAction)
            }
            ForEach(mirror.beams) { (row: ColorAlchemySpiresBeamRow) in
                reading(row.label, row.value, "beam.\(row.id)")
            }
        }
    }

    /// The picker button of plinth `cell`: identifier "cas.plinth.c", label "Choose <plinth>" (", chosen" once
    /// chosen), title "r,c" (row and column from 1, "✓" appended once chosen).
    private func plinthButton(_ cell: ColorAlchemySpiresCellRow) -> some View {
        let chosen: Bool = mirror.pickedPlinth == cell.id
        let title: String = "\(cell.row + 1),\(cell.column + 1)" + (chosen ? " \u{2713}" : "")
        return button(chosen ? "\(cell.label), chosen" : "Choose \(cell.label)", "plinth.\(cell.id)", title: title) {
            pickPlinth(cell.id)
        }
    }

    /// The picker button of tray kind `kind`: identifier "cas.kind.k", label "Choose <kind label>, <count>" (",
    /// chosen" once chosen), title "Kind k" ("✓" appended once chosen).
    private func kindButton(_ kind: ColorAlchemySpiresKindRow) -> some View {
        let chosen: Bool = mirror.pickedKind == kind.id
        let title: String = "Kind \(kind.id + 1)" + (chosen ? " \u{2713}" : "")
        let label: String = "\(kind.label), \(kind.value)"
        return button(chosen ? "\(label), chosen" : "Choose \(label)", "kind.\(kind.id)", title: title) {
            pickKind(kind.id)
        }
    }

    /// A reading element: the visible "label: value" with the VoiceOver label and value, identifier "cas.<name>".
    private func reading(_ label: String, _ value: String, _ name: String) -> some View {
        Text("\(label): \(value)")
            .accessibilityLabel(label)
            .accessibilityValue(value)
            .accessibilityIdentifier(ColorAlchemySpiresPresenter.identifier(name))
    }

    /// The shared `PuzzlePanelButton` with accessibility label `label`, identifier "cas.<name>" and visible `title`
    /// (the label when nil).
    private func button(_ label: String, _ name: String, title: String? = nil,
                        action: @escaping () -> Void) -> some View {
        PuzzlePanelButton(label, identifier: ColorAlchemySpiresPresenter.identifier(name), title: title,
                          action: action)
    }
}
#endif
