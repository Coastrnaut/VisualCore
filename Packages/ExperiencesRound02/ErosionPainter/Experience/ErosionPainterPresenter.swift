// ErosionPainterPresenter - feature 523 (R02-G23-03) T-R02G2303-005 (FR-R02G2303-003, 004, 005, 007, 010;
// clarifications Q3, Q4, Q5). Draws the adapter's immutable snapshot with `ErosionPainterBoardScene` at the host's
// quality tier (tier n is the catalog's `level-n`, richest first; the levels are the Core's `qualityProfile` names, the
// names of `ErosionPainterTier.all`), keeps a log of every tier change with its reason, stills the water dashes, the
// falling rain, the weather and the sky drift under Reduce Motion (`u_motion` 0) and caps the glow under Reduce
// Flashing (the glow gain per tier: level-0 1.5, level-1 1.0, level-2 none; the cap 0.5). Nothing moves the terrain by
// time: the shown epoch is the adapter's presentation state (`erosion.show`, the epochs run at an opening and after
// every action) and is never advanced by time; only the dashes, the rain, the weather and the sky drift move with the
// presentation time. The tutorial of the first levels is shown in words, as presentation, not as a kernel stage. A
// refused action is shown in words. A memory warning releases the GPU objects; the next frame rebuilds them. The
// presenter only reads `core.snapshot`: no drawing result reaches the kernel (renderer purity). Its probes (two
// backdrop corners) let the verification runner check a frame (the round-two X gates require them): the two lower
// corners, whose sky lies below the sunset band and the weather wisps at every aspect 0.4 ... 2.5 (the upper corners
// sit in the sunset band, Rec. 709 luma about 50 of 255, so they are not `dark`). Modelled on
// `MyceliumArchitectPresenter` (feature 513).
// Feature 524 (R02-G23-04) T-R02G2304-006 (FR-R02G2304-001 … 006, 008, 009, 011, 013, 014; clarifications Q2–Q5): a
// canvas touch goes through the presenter's `ErosionPainterGestureController` with the drawn snapshot, the view size in
// points, the panel's tool and the presenter's view orbit (`pointer(_:viewSize:port:)`, reached through the shell's
// `handlePointer`). The presenter owns the presentation state (the tool, the previewed change, the inspected cell and
// the orbit) and applies it through the adapter: every frame draws a copy of the core with `setTool`, `setPreview` or
// `clearPreview`, `inspect` and `setOrbit` (or `resetView`) applied (the kernel's own preview, judged by its change
// rule and erosion; an inspection off the board and an orbit outside its bounds are corrected by the adapter), so the
// drawn snapshot carries the ghost streaks, the inspection ring and the orbit, and the scene draws with
// `snapshot.orbit.camera(aspect:)`, the camera the picker reads. The copy never reaches the host: the host's core, its
// digest and its save do not change. A cell tap or press sends one `cell.raise`, `cell.lower`, `cell.spillway`,
// `cell.rain` or `cell.clear` [column, row], a cloud drag a `cell.clear` and a `cell.rain` (each through
// ``send(_:_:port:)``, dropping the preview), a gauge press or scrub `erosion.show [epoch]` (presentation only); a tap
// on a cell the tool cannot change inspects it (the description gives the kernel's cell words) and a second tap
// clears; two fingers orbit; a double tap on empty space or "Reset view" returns to the authored view. A gesture that
// does nothing for a stated reason (the play not running, a fixed cloud, a refused cloud move) says it in the mirror's
// message and the description (the controller's texts verbatim). A preview is named in words (the predicted verdict,
// or the refusal with its reason code). A refused action is shown in the panel and its bare code kept in the refusal
// log (at most 64). An opening, `level.next`, reset or restore (a new level number, or records that no longer extend
// the followed ones) returns the tool, the preview, the inspection and the orbit to their defaults, as the adapter
// does. The probes, the tiers and the fallback are unchanged. Modelled on `MyceliumArchitectPresenter` (feature 514).
#if os(iOS)
import ErosionPainterCore
import Foundation
import SwiftUI
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes

/// What the controls show: the latest state the presenter described, the shown epoch and the panel's selection (the
/// cell cursor).
@MainActor
@Observable
final class ErosionPainterMirror {
    /// The level number (1 ... 100).
    var levelNumber: Int = 1
    /// The actions left.
    var actionsLeft: Int = 0
    /// The action budget.
    var budget: Int = 0
    /// A one-line status: "Ready", "Playing", "Won" or "Failed: " and the failure in words.
    var status: String = ""
    /// The failure in words, if the play failed.
    var failureText: String?
    /// The progress in words (the kernel's progress description).
    var measureLabel: String = ""
    /// The level in words.
    var targetLabel: String = ""
    /// The ledger of the shown epoch in words (the kernel's ledger description).
    var ledgerLabel: String = ""
    /// The tutorial in words on levels that have one; nil otherwise.
    var tutorialText: String?
    /// The shown epoch, the adapter's (0 ... the epochs run).
    var shownEpoch: Int = 0
    /// The play followed (a copy; never sent anywhere).
    var play: ErosionPainterPlay?
    /// The text of the last refused change, if any.
    var message: String?
    /// The cursor's column (the panel's selection; clamped to the board when read).
    var column: Int = 0
    /// The cursor's row (the panel's selection; clamped to the board when read).
    var row: Int = 0
    /// The tool: what a tap on a cell and "Apply at cursor" change (feature 524; presentation only; raise at an
    /// opening).
    var tool: ErosionPainterTool = .raise
    /// The kernel actions a press or drag previews, if any (feature 524; presentation only).
    var preview: [ErosionPainterAction]?
    /// The preview in words: the predicted verdict, or the refusal; nil without a preview (feature 524).
    var previewLabel: String?
    /// The inspected cell, if any (feature 524; presentation only).
    var inspectedCell: ErosionPainterCell?
    /// Whether the camera is turned away from the authored view (feature 524; presentation only).
    var orbited: Bool = false

    /// The board's width of the followed play (1 while no play is followed).
    var boardWidth: Int { max(play?.level.width ?? 1, 1) }

    /// The board's height of the followed play (1 while no play is followed).
    var boardHeight: Int { max(play?.level.height ?? 1, 1) }

    /// The epochs run of the followed play's report (0 while no play is followed).
    var epochsRun: Int { play?.report.epochs.count ?? 0 }

    /// The cursor's column clamped to the board.
    var cursorColumn: Int { min(max(column, 0), boardWidth - 1) }

    /// The cursor's row clamped to the board.
    var cursorRow: Int { min(max(row, 0), boardHeight - 1) }

    /// The cursor's cell.
    var cursor: ErosionPainterCell { ErosionPainterCell(column: cursorColumn, row: cursorRow) }

    /// Moves the cursor `step` columns, clamped to the board.
    func moveColumn(_ step: Int) { column = min(max(cursorColumn + step, 0), boardWidth - 1) }

    /// Moves the cursor `step` rows, clamped to the board.
    func moveRow(_ step: Int) { row = min(max(cursorRow + step, 0), boardHeight - 1) }

    /// The epoch `step` epochs from the shown one, clamped to 0 ... the epochs run.
    func epoch(moved step: Int) -> Int { min(max(shownEpoch + step, 0), epochsRun) }

    /// The cursor's cell in words (the kernel's cell description), or "no cell".
    var cellLabel: String {
        guard let play else { return "no cell" }
        return play.level.cellDescription(cursor, arrangement: play.arrangement, report: play.report)
    }

    /// The shown epoch in words.
    var epochLabel: String { "epoch \(shownEpoch) of \(epochsRun)" }

    /// Takes the new `play` and presentation, and the ledger of the shown epoch in words.
    func follow(_ play: ErosionPainterPlay, shownEpoch: Int) {
        self.play = play
        self.shownEpoch = shownEpoch
        let shown = ErosionPainterSceneSnapshot(play: play, shownEpoch: shownEpoch, levelNumber: levelNumber, time: 0)
        ledgerLabel = play.level.ledgerDescription(shown.shownLedger)
    }

    /// The tool in words: "raise", "lower", "spillway" or "rain" (feature 524).
    var toolLabel: String { Self.toolLabel(tool) }

    /// `tool` in words: "raise", "lower", "spillway" or "rain" (feature 524).
    static func toolLabel(_ tool: ErosionPainterTool) -> String {
        switch tool {
        case .raise: return "raise"
        case .lower: return "lower"
        case .spillway: return "spillway"
        case .rain: return "rain"
        }
    }

    /// The inspected cell in words (the kernel's cell description), or nil without an inspection (feature 524).
    var inspectedLabel: String? {
        guard let cell = inspectedCell, let play else { return nil }
        return play.level.cellDescription(cell, arrangement: play.arrangement, report: play.report)
    }

    /// The tool, the preview, the inspection and the orbit flag back to their defaults (a new play; feature 524).
    func clearPresentation() {
        tool = .raise
        preview = nil
        previewLabel = nil
        inspectedCell = nil
        orbited = false
    }

    /// A preview in words (feature 524, clarification Q3): "Preview refused (" + the reason code (and the change
    /// rule's reason) + "): " and the refusal in words, or "Preview: " and the predicted verdict (the target canyon
    /// carved, or the failure the kernel's report names).
    static func previewText(_ preview: ErosionPainterPreview, level: ErosionPainterLevel) -> String {
        if let refusal = preview.refusal {
            var code: String = refusal.reasonCode
            if case .action(let reason) = refusal { code += ": " + reason }
            return "Preview refused (" + code + "): " + refusalText(code: refusal.reasonCode)
        }
        if let failure = preview.failure {
            return "Preview: the erosion would fail: " + level.failureDescription(failure)
        }
        return "Preview: the erosion would carve the target canyon"
    }

    /// A refused action's code without the engine's `action.rule.` prefix (the refusal log keeps bare codes).
    static func bareCode(_ code: String) -> String {
        code.hasPrefix(rulePrefix) ? String(code.dropFirst(rulePrefix.count)) : code
    }

    /// The panel's sentence for a refused action of reason code `code` (the sentence of feature 523's panel).
    static func refusalMessage(code: String) -> String {
        "That change was refused: \(refusalText(code: code))."
    }

    /// A failure in words, naming what the kernel's reason names (the level's failure description, first letter in
    /// upper case, with a full stop); nil without a failure.
    static func failureText(_ failure: ErosionPainterFailure?, level: ErosionPainterLevel) -> String? {
        guard let failure else { return nil }
        return level.failureDescription(failure).capitalizedFirst + "."
    }

    /// The prefix the engine puts before a rule's code in an action result's code.
    static let rulePrefix: String = "action.rule."

    /// A refused action's reason code in words: the rule's code (`r02-g23....`), with or without the engine's
    /// `action.rule.` prefix (an action result's code carries it).
    static func refusalText(code: String) -> String {
        let rule: String = code.hasPrefix(rulePrefix) ? String(code.dropFirst(rulePrefix.count)) : code
        switch rule {
        case "r02-g23.stage": return "the play is over: undo a failed run or go to the next level"
        case "r02-g23.action": return "that cell cannot be changed that way (off the board, not editable, above the "
            + "ceiling, below the floor, no reserve left, an outlet, off the rain sites, already rained on, the cloud "
            + "limit reached or no cloud to clear), or there is nothing to undo or redo"
        case "r02-g23.budget": return "no actions are left: run the erosion or undo a change"
        case "r02-g23.stale": return "the play changed before the action arrived"
        case "r02-g23.level": return "the next level could not be made"
        case "r02-g23.generation": return "the next level could not be made"
        case ErosionPainterExperienceRule.notWhole: return "the column, row and epoch must be whole numbers"
        case ErosionPainterExperienceRule.epoch: return "only the epochs the erosion has run can be shown"
        default: return "that action is not available now"
        }
    }
}

private extension String {
    /// The string with its first letter in upper case.
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}

/// One entry of the tier log: the tier drawn and why it changed.
struct ErosionPainterTierChange: Equatable {
    /// The tier drawn from then on (0 ... 2).
    let tier: Int
    /// Why the tier changed.
    let reason: String
}

/// The presenter of Erosion Painter.
@MainActor
final class ErosionPainterPresenter: ExperiencePresenter {
    /// The pure core this presenter draws.
    typealias Core = ErosionPainterExperienceCore

    /// The tutorial shown on levels that have one (presentation, not a kernel stage).
    static let tutorial: String = "Raise or lower the marked cells, dig spillways and place rain clouds so that the "
        + "predicted erosion carves the target canyon: every canyon cell draining toward its chevron at its target "
        + "depth, no ridge worn below its guard and the flood basin dry; then run the erosion."

    /// The most refusal codes kept in ``refusalLog`` (feature 524).
    static let refusalLogLimit: Int = 64

    /// Whether Reduce Motion is on (the dashes, the falling rain, the weather and the sky drift stand still).
    let reduceMotion: Bool
    /// Whether the glow gain is capped (Reduce Flashing).
    let reduceFlashing: Bool
    /// What the controls show.
    let mirror: ErosionPainterMirror = ErosionPainterMirror()
    /// The GL scene.
    let scene: ErosionPainterBoardScene = ErosionPainterBoardScene()
    /// Every tier change with its reason, oldest first (the tier log, FR-R02G2303-004).
    private(set) var tierLog: [ErosionPainterTierChange] = []
    /// The last snapshot drawn (tests, the description and the gestures), with the presentation state applied through
    /// the adapter (feature 524): the tool, the preview, the inspected cell and the orbit.
    private(set) var lastSnapshot: ErosionPainterSceneSnapshot?
    /// The gesture controller (feature 524): cell presses, cloud presses and drags, gauge presses and scrubs, cell
    /// taps, double taps and orbits.
    private(set) var gestures: ErosionPainterGestureController = ErosionPainterGestureController()
    /// The camera's orbit, clamped (feature 524; presentation only; passed with every pointer event).
    private(set) var orbit: ErosionPainterViewOrbit = .authored
    /// The bare codes of refused actions, oldest first, at most ``refusalLogLimit`` (feature 524).
    private(set) var refusalLog: [String] = []
    /// The host's core last drawn or described (without presentation state; feature 524).
    private var lastCore: ErosionPainterExperienceCore?
    /// The presentation time of the last frame drawn, seconds (feature 524: a refreshed snapshot keeps it).
    private var lastTime: Double = 0
    /// The level number of the play last followed (feature 524: a new one is a new play).
    private var followedLevel: Int?

    /// What a presented core depends on (feature 524): the host's core (its `==` compares the level and the play),
    /// the shown epoch (not in `==`) and the presentation state.
    private struct PresentationKey: Equatable {
        /// The host's core.
        let core: ErosionPainterExperienceCore
        /// The core's shown epoch.
        let shownEpoch: Int
        /// The tool.
        let tool: ErosionPainterTool
        /// The previewed kernel actions.
        let preview: [ErosionPainterAction]?
        /// The inspected cell.
        let inspected: ErosionPainterCell?
        /// The orbit.
        let orbit: ErosionPainterViewOrbit
    }

    /// The last presented core with its key (feature 524): the preview's erosion runs once per change, not per frame.
    private var presentedCache: (key: PresentationKey, core: ErosionPainterExperienceCore)?

    /// The frame probes' points (fractions of the view, origin top left): the lower left and lower right corners.
    static let probePoints: [(name: String, x: Double, y: Double)] = [
        ("backdrop-bottom-left", 0.02, 0.98),
        ("backdrop-bottom-right", 0.98, 0.98),
    ]

    /// A presenter with the given accessibility settings.
    init(reduceMotion: Bool, reduceFlashing: Bool) {
        self.reduceMotion = reduceMotion
        self.reduceFlashing = reduceFlashing
        scene.reducedMotion = reduceMotion
        scene.reducedFlash = reduceFlashing
    }

    /// The tests' seam: before `setup`, replaces the board program's fragment source with one that does not compile.
    func breakBoardShader() {
        scene.boardFragment = "this is not a shader;"
    }

    /// Why the scene draws its fallback; nil while the programs work.
    var fallbackReason: String? { scene.fallbackReason }

    /// The quality levels drawn, richest first: the names of the Core's `qualityProfile` (`level-0` ... `level-2`, the
    /// names of `ErosionPainterTier.all`), as many as the Core's `qualityTiers`.
    var qualityLevels: [String] {
        var names: [String] = []
        for tier in 0..<Core.qualityTiers { names.append(ErosionPainterTier.of(tier).name) }
        return names
    }

    /// Records the registry and the aspect.
    func setup(_ context: RenderContext) throws {
        scene.setup(context)
    }

    /// Follows the new drawable size.
    func resize(_ context: RenderContext) {
        scene.resize(context)
    }

    /// Follows `core`'s play and presentation in the mirror when they changed. A new play (an opening, `level.next`,
    /// reset or restore: another level number, or records that do not extend the followed ones) returns the tool, the
    /// preview, the inspection and the orbit to their defaults (feature 524), as the adapter's own reset does.
    private func follow(_ core: ErosionPainterExperienceCore) {
        lastCore = core
        let previous: ErosionPainterPlay? = mirror.play
        let changed: Bool = previous != core.play || mirror.shownEpoch != core.shownEpoch
            || mirror.levelNumber != core.levelNumber || followedLevel != core.levelNumber
        guard changed else {
            return
        }
        let fresh: Bool = Self.isNewPlay(previous, core.play, followedLevel: followedLevel,
                                         levelNumber: core.levelNumber)
        followedLevel = core.levelNumber
        mirror.levelNumber = core.levelNumber
        mirror.follow(core.play, shownEpoch: core.shownEpoch)
        if fresh { clearPresentation() }
    }

    /// Whether `next` (of level `levelNumber`) is a new play after `previous` (of level `followedLevel`): no play was
    /// followed, the level number changed, or `next`'s records do not extend `previous`'s (a reset or a restore; the
    /// records are append-only, undo and redo included).
    static func isNewPlay(_ previous: ErosionPainterPlay?, _ next: ErosionPainterPlay, followedLevel: Int?,
                          levelNumber: Int) -> Bool {
        guard let previous, followedLevel == levelNumber else { return true }
        let old: [ErosionPainterRecord] = previous.records
        let new: [ErosionPainterRecord] = next.records
        guard new.count >= old.count else { return true }
        return !new.starts(with: old)
    }

    /// Returns the tool, the preview, the inspection and the orbit to their defaults and cancels a gesture in progress
    /// (feature 524: a new play).
    private func clearPresentation() {
        mirror.clearPresentation()
        if gestures.state != .idle { gestures.cancel() }
        orbit = .authored
        refresh()
    }

    /// `core` with the presentation state applied through the adapter (feature 524): `setTool`, `setPreview` (the
    /// kernel's own preview of the change) or `clearPreview`, `inspect` and `setOrbit` (clamped) or `resetView`. A
    /// copy: the host's core, its digest and its save do not change. Cached while nothing it reads changes.
    private func presented(_ core: ErosionPainterExperienceCore) -> ErosionPainterExperienceCore {
        let key: PresentationKey = PresentationKey(core: core, shownEpoch: core.shownEpoch, tool: mirror.tool,
                                                   preview: mirror.preview, inspected: mirror.inspectedCell,
                                                   orbit: orbit)
        if let cached = presentedCache, cached.key == key { return cached.core }
        var copy: ErosionPainterExperienceCore = core
        copy.setTool(mirror.tool)
        if let change = mirror.preview {
            copy.setPreview(change)
        } else {
            copy.clearPreview()
        }
        copy.inspect(mirror.inspectedCell)
        if orbit.isAuthored {
            copy.resetView()
        } else {
            copy.setOrbit(orbit)
        }
        presentedCache = (key: key, core: copy)
        return copy
    }

    /// Takes what the adapter made of the presentation state into the presenter and the mirror (feature 524): the
    /// inspection (none off the board), the orbit (clamped) and the preview in words.
    private func absorb(_ shown: ErosionPainterExperienceCore) {
        if mirror.inspectedCell != shown.inspected { mirror.inspectedCell = shown.inspected }
        if orbit != shown.orbit { orbit = shown.orbit }
        let orbited: Bool = !orbit.isAuthored
        if mirror.orbited != orbited { mirror.orbited = orbited }
        var label: String?
        if let preview = shown.preview { label = ErosionPainterMirror.previewText(preview, level: shown.play.level) }
        if mirror.previewLabel != label { mirror.previewLabel = label }
    }

    /// Re-applies the presentation state to the last core seen, so tests, the description and the next gesture read
    /// it (feature 524). The last snapshot is replaced only once a frame was drawn (the probes and the gestures wait
    /// for the first frame).
    private func refresh() {
        guard let base = lastCore else { return }
        let shown: ErosionPainterExperienceCore = presented(base)
        absorb(shown)
        if lastSnapshot != nil { lastSnapshot = shown.snapshot(time: lastTime) }
    }

    /// Draws `core` at host tier `tier`, logging tier changes; the drawn snapshot carries the presentation state.
    func draw(_ core: ErosionPainterExperienceCore, tier: Int, context: RenderContext, frame: FrameInfo) throws {
        let drawn: ErosionPainterTier = ErosionPainterTier.of(tier)
        if tierLog.last?.tier != drawn.index {
            let reason: String = tierLog.isEmpty ? "first frame" : "quality controller changed the tier"
            tierLog.append(ErosionPainterTierChange(tier: drawn.index, reason: reason))
        }
        follow(core)
        let time: Double = frame.time.isFinite ? max(0, frame.time) : 0
        lastTime = time
        let shown: ErosionPainterExperienceCore = presented(core)
        absorb(shown)
        let snapshot: ErosionPainterSceneSnapshot = shown.snapshot(time: time)
        lastSnapshot = snapshot
        try scene.render(snapshot, tier: drawn, context: context, frame: frame)
    }

    /// Releases every GPU object.
    func teardown(_ context: RenderContext) {
        scene.release()
    }

    /// Releases every GPU object (memory warning); the next frame rebuilds them.
    func shedCaches() {
        scene.release()
    }

    /// The frame probes of the frame last drawn: the lower left and lower right corners (``probePoints``), outside the
    /// terrain, the gauge, the pips and the actions bars (the camera fits the scene's box inside a 6 % margin per
    /// side), are `dark` (the sky below the sunset band) once a snapshot was drawn by the real scene; none otherwise.
    func probes(_ core: ErosionPainterExperienceCore) -> [FrameProbe] {
        guard lastSnapshot != nil, scene.fallbackReason == nil else { return [] }
        var probes: [FrameProbe] = []
        for point in Self.probePoints {
            if let probe = FrameProbe(name: point.name, x: point.x, y: point.y,
                                      expected: FrameColorClass.dark.rawValue) {
                probes.append(probe)
            }
        }
        return probes
    }

    /// The state in words; also refreshes the mirror. Since feature 524 it ends with the tool, the preview in words,
    /// the inspected cell's words ("Inspected " and the kernel's cell description) and the last explanation or refusal.
    func describe(_ core: ErosionPainterExperienceCore) -> String {
        let play: ErosionPainterPlay = core.play
        let level: ErosionPainterLevel = play.level
        follow(core)
        refresh()
        mirror.levelNumber = core.levelNumber
        mirror.actionsLeft = play.actionsLeft
        mirror.budget = level.budget
        mirror.tutorialText = level.tutorial ? Self.tutorial : nil
        let sites: String = level.rainSites.map { " on \($0.count) rain sites" } ?? ""
        mirror.targetLabel = "Level: \(level.width) x \(level.height) terrain, \(level.canyon.count) canyon cells, "
            + "\(level.ridges.count) ridges, \(level.basin.count) basin cells, \(level.outlets.count) outlets, "
            + "\(level.editable.count) editable cells, reserve \(level.reserve), up to \(level.maxClouds) clouds"
            + sites + ", \(level.fixedRain.count) fixed rain, \(level.epochs) epochs, \(level.budget) actions"
        let measure: String = level.progressDescription(report: play.report, actionsLeft: play.actionsLeft)
        mirror.measureLabel = measure
        var text: String = "Erosion Painter level \(core.levelNumber). "
        text += measure + ". "
        let won: Bool = play.stage == .won || (play.stage == .result && play.failure == nil)
        let failed: Bool = play.stage == .failed || play.stage == .result
        if won {
            text += "The target canyon was carved."
            mirror.status = "Won"
            mirror.failureText = nil
        } else if failed {
            let reason: String = ErosionPainterMirror.failureText(play.failure, level: level) ?? "The run failed."
            text += reason
            mirror.status = "Failed: " + reason
            mirror.failureText = reason
        } else {
            var played: Bool = false
            for record in play.records where record.kind != .begin && record.kind != .dismissTutorial {
                played = true
            }
            mirror.status = played ? "Playing" : "Ready"
            mirror.failureText = nil
        }
        var extras: [String] = ["Tool: " + mirror.toolLabel]
        if let preview = mirror.previewLabel { extras.append(preview) }
        if let inspected = mirror.inspectedLabel { extras.append("Inspected " + inspected) }
        if let message = mirror.message { extras.append(message) }
        for extra in extras {
            if !text.hasSuffix(" ") { text += " " }
            text += extra.hasSuffix(".") ? extra : extra + "."
        }
        return text
    }

    /// The control panel: every kernel control sends through ``send(_:_:port:)`` (refusals shown and logged); the tool
    /// buttons, "Apply at cursor", "Inspect: none" and "Reset view" reach the presenter (feature 524).
    func makeControls(_ port: ExperienceActionPort) -> AnyView {
        AnyView(ErosionPainterControls(port: port, mirror: mirror,
                                       sendAction: { [weak self] (control: String, values: [Double]) in
                                           self?.send(control, values, port: port)
                                       },
                                       chooseTool: { [weak self] (tool: ErosionPainterTool) in
                                           self?.chooseTool(tool)
                                       },
                                       applyAtCursor: { [weak self] in
                                           self?.applyAtCursor(port: port)
                                       },
                                       inspect: { [weak self] (cell: ErosionPainterCell?) in
                                           self?.inspect(cell)
                                       },
                                       resetView: { [weak self] in
                                           self?.resetView()
                                       }))
    }

    // MARK: Gestures and presentation (feature 524)

    /// The gesture controller's state (diagnostics, FR-R02G2304-013).
    var gestureState: ErosionPainterGestureController.State { gestures.state }

    /// The tool (diagnostics; the panel's).
    var tool: ErosionPainterTool { mirror.tool }

    /// The previewed kernel actions, if any (diagnostics).
    var previewChange: [ErosionPainterAction]? { mirror.preview }

    /// The inspected cell, if any (diagnostics).
    var inspectedCell: ErosionPainterCell? { mirror.inspectedCell }

    /// The canvas gestures change cells, place, clear and move clouds, and show epochs; the preview, the inspection
    /// and the orbit are presentation state.
    var gestureActions: Set<String> {
        ["cell.raise", "cell.lower", "cell.spillway", "cell.rain", "cell.clear", "erosion.show"]
    }

    /// The native controls send every declared control.
    var nativeActions: Set<String> { Set(Core.actionIDs) }

    /// Routes a canvas touch through the gesture controller with the drawn snapshot, the view size in points, the tool
    /// and the orbit, and applies what it returns, in order: a kernel action through ``send(_:_:port:)`` (one each; the
    /// preview is dropped), an epoch through `erosion.show [epoch]` (presentation only), an inspection, a preview
    /// (judged by the adapter and drawn), an orbit, a reset view and an explanation to the mirror's message. A
    /// finished, orbiting or cancelled gesture leaves no preview. Nothing happens before the first frame is drawn.
    func pointer(_ event: PointerEvent, viewSize: Vec2, port: ExperienceActionPort) {
        guard let drawn = lastSnapshot else { return }
        let actions: [ErosionPainterGestureAction] = gestures.handle(event, viewSize: viewSize, snapshot: drawn,
                                                                     tool: mirror.tool, orbit: orbit)
        for action in actions { apply(action, port: port) }
        let state: ErosionPainterGestureController.State = gestures.state
        if state == .idle || state == .orbiting || state == .cancelled { mirror.preview = nil }
        refresh()
    }

    /// Applies one gesture action (see ``pointer(_:viewSize:port:)``).
    private func apply(_ action: ErosionPainterGestureAction, port: ExperienceActionPort) {
        switch action {
        case let .send(control, values):
            mirror.preview = nil
            send(control, values, port: port)
        case let .showEpoch(epoch):
            send("erosion.show", [Double(epoch)], port: port)
        case let .inspect(cell):
            mirror.inspectedCell = cell
        case let .preview(change):
            mirror.preview = change
        case .clearPreview:
            mirror.preview = nil
        case let .orbit(turned):
            orbit = turned.clamped()
        case .resetView:
            orbit = .authored
        case let .explain(reason):
            mirror.message = reason
        }
    }

    /// Cancels the touches in progress (suspension): nothing is sent and the preview disappears.
    func cancelPointers() {
        gestures.cancel()
        mirror.preview = nil
        refresh()
    }

    /// Chooses the tool ("Raise tool", "Lower tool", "Spillway tool" or "Rain tool"; presentation only, nothing is
    /// sent).
    func chooseTool(_ tool: ErosionPainterTool) {
        mirror.tool = tool
        refresh()
    }

    /// "Apply at cursor": sends the tool's change (`cell.raise`, `cell.lower`, `cell.spillway` or `cell.rain`) on the
    /// panel's cursor cell through ``send(_:_:port:)``.
    @discardableResult
    func applyAtCursor(port: ExperienceActionPort) -> ActionResult {
        let cell: ErosionPainterCell = mirror.cursor
        return send(mirror.tool.controlID, [Double(cell.column), Double(cell.row)], port: port)
    }

    /// Inspects `cell`, or clears the inspection with nil ("Inspect: none") or a cell off the board (presentation
    /// only).
    func inspect(_ cell: ErosionPainterCell?) {
        mirror.inspectedCell = cell
        refresh()
    }

    /// Returns the camera to the authored view ("Reset view"; presentation only).
    func resetView() {
        orbit = .authored
        refresh()
    }

    /// Sends `control` with `values`, shows a refusal in words in the panel and keeps its bare code in ``refusalLog``;
    /// an accepted action leaves no message.
    @discardableResult
    func send(_ control: String, _ values: [Double], port: ExperienceActionPort) -> ActionResult {
        // Cleared first, so the description the shell takes after an accepted action carries no stale message.
        mirror.message = nil
        let result: ActionResult = port.send(control, values)
        if !result.isAccepted {
            mirror.message = ErosionPainterMirror.refusalMessage(code: result.code)
            refusalLog.append(ErosionPainterMirror.bareCode(result.code))
            if refusalLog.count > Self.refusalLogLimit {
                refusalLog.removeFirst(refusalLog.count - Self.refusalLogLimit)
            }
        }
        refresh()
        return result
    }
}
#endif
