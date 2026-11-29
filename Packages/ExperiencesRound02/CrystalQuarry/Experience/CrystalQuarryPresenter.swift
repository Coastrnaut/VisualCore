// CrystalQuarryPresenter — feature 533 (R02-G24-03) T-R02G2403-005 (FR-R02G2403-003, 004, 005, 007, 010;
// clarifications Q3, Q4, Q5; research R11). Draws the adapter's immutable snapshot with `CrystalQuarryBoardScene` at
// the host's quality tier (tier n is the catalog's `level-n`, richest first; the levels are the Core's
// `qualityProfile` names, the names of `CrystalQuarryTier.all`), keeps a log of every tier change with its reason,
// stills the dashes, the sparkle and the dust under Reduce Motion (`u_motion` 0) and caps the glow and the gems' blaze
// under Reduce Flashing (the glow gain per tier: level-0 1.5, level-1 1.0, level-2 none; the cap 0.5).
//
// The lift fraction (research R11) is presentation state: the host hands the presenter the engine's core by value, so
// the presenter keeps its own copy of it (`liftCore`) while the level and the play stay the same, asks that copy for
// the snapshot at the frame's time and then calls its `noteShown(time:)`, so the first frame after a commit is drawn
// at f = 0 and the lifted pieces rise over the next 0.5 s; any change of the play (undo, redo, `level.next`, reset,
// restore) replaces the copy, so a commit redone after an undo rises again. The engine's state and digest never see
// it. Under Reduce Motion the snapshot has f = 1 at once.
//
// The tutorial of the first levels is shown in words, as presentation, not as a kernel stage. A refused action is
// shown in words. A memory warning releases the GPU objects; the next frame rebuilds them. The presenter only reads
// the core: no drawing result reaches the kernel (renderer purity). Its probes (two backdrop corners) let the
// verification runner check a frame (the round-two X gates require them): the two upper corners (0.02, 0.02) and
// (0.98, 0.02), class `dark` (both quarry colours have Rec. 709 luma below 40 of 255 and nothing is drawn above
// z = 2.1, inside the camera's fitted margin). Modelled on `ErosionPainterPresenter` (feature 523, as recorded at
// R02-G23-03).
// Feature 534 (R02-G24-04) T-R02G2404-006 (FR-R02G2404-001 … 006, 008, 009, 011, 012, 013, 014; clarifications
// Q1–Q5): a canvas touch goes through the presenter's `CrystalQuarryGestureController` with the drawn snapshot, the
// view size in points and the presenter's view orbit (`pointer(_:viewSize:port:)`, reached through the shell's
// `handlePointer`). The presenter owns the presentation state (the previewed kernel actions, the inspected cell and the
// orbit) and applies it through the adapter: a copy of the host's core gets `setPreview` (the kernel's own preview,
// `CrystalQuarryPlay.apply` on a copy of the play) or `clearPreview`, `inspect` and `setOrbit` (or `resetView`), and
// every frame draws the lift copy's snapshot carrying that copy's preview, inspection and orbit, so the drawn snapshot
// has the ghost fractures and lifts, the inspection ring and the orbit, and the scene draws with
// `snapshot.orbit.camera(aspect:)`, the camera the picker reads. The copy never reaches the host: the host's core, its
// digest and its save do not change. A stroke sends `plane.select [index]` (when the plane changes) and `cell.split
// [column, row]`, a tap or press on a loose piece one `cell.lift` or `cell.unlift [column, row]` (each through
// ``send(_:_:port:)``, dropping the preview); a tap on a gem, on bedrock or on any cell outside playing inspects it
// (the description gives the kernel's cell words) and a second tap clears; two fingers orbit; a double tap on empty
// space or "Reset view" returns to the authored view; "Inspect at cursor" inspects the panel's cursor cell and
// "Inspect: none" clears. A gesture that does nothing for a stated reason (the play not running, bedrock, a stroke off
// the slab, ambiguous or without a plane, a refused stroke) says it in the mirror's message and the description (the
// controller's texts verbatim). A preview is named in words (the split's cost and energy, the seams it crosses, the
// progress of the changed plan and its verdict, or the refusal with its reason code), so no ghost is carried by hue
// alone. Every refusal — an action the kernel refused after it was sent, or a stroke the change rule refuses at release
// — is shown and kept in the refusal log with its bare reason code and the level number (at most 64 entries, on the
// device only). An opening, `level.next`, reset or restore (a new level number, or records that no longer extend the
// followed ones) returns the preview, the inspection and the orbit to their defaults, as the adapter does. The gesture
// state, the preview, the inspected cell and the orbit are exposed for diagnostics. The probes, the tiers, the lift
// copy and the fallback are unchanged. Modelled on `ErosionPainterPresenter` (feature 524, T-R02G2304-006).
#if os(iOS)
import CrystalQuarryCore
import Foundation
import SwiftUI
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes

/// What the controls show: the latest state the presenter described and the panel's selection (the cell cursor).
@MainActor
@Observable
final class CrystalQuarryMirror {
    /// The level number (1 ... 100).
    var levelNumber: Int = 1
    /// The actions left.
    var actionsLeft: Int = 0
    /// The action budget.
    var budget: Int = 0
    /// A one-line status: "Ready", "Planning", "Won" or "Failed: " and the failure in words.
    var status: String = ""
    /// The failure in words, if the commit failed.
    var failureText: String?
    /// The progress in words (the kernel's progress description).
    var measureLabel: String = ""
    /// The level in words.
    var targetLabel: String = ""
    /// The plan's splits in words (the kernel's step descriptions) and its lifts.
    var planLabel: String = ""
    /// The tutorial in words on levels that have one; nil otherwise.
    var tutorialText: String?
    /// The play followed (a copy; never sent anywhere).
    var play: CrystalQuarryPlay?
    /// The text of the last refused change, if any.
    var message: String?
    /// The cursor's column (the panel's selection; clamped to the lattice when read).
    var column: Int = 0
    /// The cursor's row (the panel's selection; clamped to the lattice when read).
    var row: Int = 0
    /// The kernel actions a stroke or press previews, if any (feature 534; presentation only).
    var preview: [CrystalQuarryAction]?
    /// The preview in words: the split's record, the changed plan's progress and verdict, or the refusal; nil without
    /// a preview (feature 534).
    var previewLabel: String?
    /// The inspected cell, if any (feature 534; presentation only).
    var inspectedCell: CrystalQuarryCell?
    /// Whether the camera is turned away from the authored view (feature 534; presentation only).
    var orbited: Bool = false

    /// The lattice width of the followed play (1 while no play is followed).
    var latticeWidth: Int { max(play?.level.width ?? 1, 1) }

    /// The lattice height of the followed play (1 while no play is followed).
    var latticeHeight: Int { max(play?.level.height ?? 1, 1) }

    /// The number of planes of the followed play's level (1 while no play is followed).
    var planeCount: Int { max(play?.level.planes.count ?? 1, 1) }

    /// The index of the selected plane in the level's planes (0 while no play is followed).
    var planeIndex: Int {
        guard let play else { return 0 }
        return play.level.planes.firstIndex(of: play.selected) ?? 0
    }

    /// The cursor's column clamped to the lattice.
    var cursorColumn: Int { min(max(column, 0), latticeWidth - 1) }

    /// The cursor's row clamped to the lattice.
    var cursorRow: Int { min(max(row, 0), latticeHeight - 1) }

    /// The cursor's cell.
    var cursor: CrystalQuarryCell { CrystalQuarryCell(column: cursorColumn, row: cursorRow) }

    /// Moves the cursor `step` columns, clamped to the lattice.
    func moveColumn(_ step: Int) { column = min(max(cursorColumn + step, 0), latticeWidth - 1) }

    /// Moves the cursor `step` rows, clamped to the lattice.
    func moveRow(_ step: Int) { row = min(max(cursorRow + step, 0), latticeHeight - 1) }

    /// The plane index `step` planes from the selected one, clamped to 0 ..< the level's plane count.
    func plane(moved step: Int) -> Int { min(max(planeIndex + step, 0), planeCount - 1) }

    /// The cursor's cell in words (the kernel's cell description), or "no cell".
    var cellLabel: String {
        guard let play else { return "no cell" }
        return play.level.cellDescription(cursor, plan: play.plan, report: play.report)
    }

    /// The selected plane in words: "plane 2 of 5, vertical plane 3", or "no plane".
    var planeLabel: String {
        guard let play else { return "no plane" }
        return "plane \(planeIndex + 1) of \(play.level.planes.count), \(play.selected.words)"
    }

    /// Takes the new `play` and the plan in words.
    func follow(_ play: CrystalQuarryPlay) {
        self.play = play
        planLabel = Self.planText(play)
    }

    /// The plan of `play` in words: each split (the kernel's step description) and the lifted pieces, or "no splits
    /// and no lifts planned".
    static func planText(_ play: CrystalQuarryPlay) -> String {
        var parts: [String] = []
        for step in play.report.steps { parts.append(play.level.stepDescription(step)) }
        var lifted: [String] = []
        for piece in play.plan.lifts { lifted.append(piece.words) }
        if !lifted.isEmpty { parts.append("lifting " + lifted.joined(separator: ", ")) }
        return parts.isEmpty ? "no splits and no lifts planned" : parts.joined(separator: "; ")
    }

    /// The inspected cell in words (the kernel's cell description for the current plan and report), or nil without an
    /// inspection (feature 534).
    var inspectedLabel: String? {
        guard let cell = inspectedCell, let play else { return nil }
        return play.level.cellDescription(cell, plan: play.plan, report: play.report)
    }

    /// The preview, the inspection and the orbit flag back to their defaults (a new play; feature 534).
    func clearPresentation() {
        preview = nil
        previewLabel = nil
        inspectedCell = nil
        orbited = false
    }

    /// How many of `actions` spend an action (a split or a lift; feature 534).
    static func spent(_ actions: [CrystalQuarryAction]) -> Int {
        var count: Int = 0
        for action in actions {
            switch action {
            case .split, .lift: count += 1
            default: break
            }
        }
        return count
    }

    /// A preview in words (feature 534, clarifications Q2, Q3): "Preview refused (" + the reason code (and the change
    /// rule's reason) + "): " and the refusal in words; or "Preview: " and, for a split, the kernel's step description
    /// (its cost of the energy left) and the seams it crosses (critical ones named), then the changed plan's progress
    /// (targets exposed, seams exposed, pieces supported, energy left, `actionsLeft` actions left) and its verdict.
    static func previewText(_ preview: CrystalQuarryPreview, level: CrystalQuarryLevel, actionsLeft: Int) -> String {
        if let refusal = preview.refusal {
            var code: String = refusal.reasonCode
            if case .action(let reason) = refusal { code += ": " + reason }
            return "Preview refused (" + code + "): " + refusalText(code: refusal.reasonCode)
        }
        guard let report = preview.report else { return "Preview: nothing to judge" }
        var parts: [String] = []
        if let step = preview.step {
            parts.append(level.stepDescription(step))
            var crossed: [String] = []
            for seam in step.crossedSeams { crossed.append(level.seamDescription(seam)) }
            parts.append(crossed.isEmpty ? "crossing no seam" : "crossing " + crossed.joined(separator: ", "))
        }
        parts.append(level.progressDescription(report: report, actionsLeft: max(actionsLeft, 0)))
        if let failure = report.failure {
            parts.append("the commit would fail: " + level.failureDescription(failure))
        } else {
            parts.append("the commit would expose every target gem")
        }
        return "Preview: " + parts.joined(separator: "; ")
    }

    /// A refused action's code without the engine's `action.rule.` prefix (the refusal log keeps bare codes).
    static func bareCode(_ code: String) -> String {
        code.hasPrefix(rulePrefix) ? String(code.dropFirst(rulePrefix.count)) : code
    }

    /// The panel's sentence for a refused action of reason code `code` (the sentence of feature 533's panel).
    static func refusalMessage(code: String) -> String {
        "That change was refused: \(refusalText(code: code))."
    }

    /// The opening of the gesture controller's explanation of a refused stroke
    /// (`CrystalQuarryGestureController.refusalReason(_:)`), followed by the reason code.
    static let strokeRefusalPrefix: String = "The stroke cannot split here ("

    /// The bare reason code of a refused stroke's explanation (the text after ``strokeRefusalPrefix`` up to ":" or
    /// ")"), or nil for any other explanation (feature 534).
    static func strokeRefusalCode(_ reason: String) -> String? {
        guard reason.hasPrefix(strokeRefusalPrefix) else { return nil }
        var code: String = ""
        for character in reason.dropFirst(strokeRefusalPrefix.count) {
            if character == ":" || character == ")" { break }
            code.append(character)
        }
        return code.isEmpty ? nil : code
    }

    /// A failure in words, naming what the kernel's reason names (the level's failure description, first letter in
    /// upper case, with a full stop); nil without a failure.
    static func failureText(_ failure: CrystalQuarryFailure?, level: CrystalQuarryLevel) -> String? {
        guard let failure else { return nil }
        return level.failureDescription(failure).capitalizedFirst + "."
    }

    /// The prefix the engine puts before a rule's code in an action result's code.
    static let rulePrefix: String = "action.rule."

    /// A refused action's reason code in words: the rule's code (`r02-g24....`), with or without the engine's
    /// `action.rule.` prefix (an action result's code carries it).
    static func refusalText(code: String) -> String {
        let rule: String = code.hasPrefix(rulePrefix) ? String(code.dropFirst(rulePrefix.count)) : code
        switch rule {
        case "r02-g24.stage": return "the level is over: undo a failed commit or go to the next level"
        case "r02-g24.action": return "that cannot be done here (off the lattice, bedrock, a lifted piece, a "
            + "repeated split, an empty side, a piece not lifted, the plane already selected, one direction only), or "
            + "there is nothing to take back, undo or redo"
        case "r02-g24.budget": return "no actions are left: take back a split or a lift, or commit"
        case "r02-g24.stale": return "the play changed before the action arrived"
        case "r02-g24.level": return "the next level could not be made"
        case "r02-g24.generation": return "the next level could not be made"
        case CrystalQuarryExperienceRule.notWhole: return "the column, row and plane must be whole numbers"
        case CrystalQuarryExperienceRule.plane: return "this level has no plane of that number"
        default: return "that action is not available now"
        }
    }
}

private extension String {
    /// The string with its first letter in upper case.
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}

/// One entry of the tier log: the tier drawn and why it changed.
struct CrystalQuarryTierChange: Equatable {
    /// The tier drawn from then on (0 ... 2).
    let tier: Int
    /// Why the tier changed.
    let reason: String
}

/// One entry of the refusal log (feature 534): the bare reason code of a refused action or stroke and the level it was
/// refused on. Kept on the device only.
struct CrystalQuarryRefusalEntry: Equatable {
    /// The bare reason code (`r02-g24.action`, `r02-g24.budget`, `r02-g24.stage`, …).
    let code: String
    /// The level number (1 … 100) the refusal happened on.
    let levelNumber: Int

    /// The entry in words: "r02-g24.budget on level 12".
    var words: String { code + " on level \(levelNumber)" }
}

/// The presenter of Crystal Quarry.
@MainActor
final class CrystalQuarryPresenter: ExperiencePresenter {
    /// The pure core this presenter draws.
    typealias Core = CrystalQuarryExperienceCore

    /// The tutorial shown on levels that have one (presentation, not a kernel stage).
    static let tutorial: String = "Select a cleavage plane and split pieces of the slab along it, mark pieces to "
        + "lift, then commit: every target gem must be exposed, no split may cross a critical seam or run out of "
        + "energy, no lifted piece may carry a critical gem and every remaining piece must stay supported."

    /// The most entries kept in ``refusalLog`` (feature 534).
    static let refusalLogLimit: Int = 64

    /// Whether Reduce Motion is on (the dashes, the sparkle and the dust stand still; a commit's lift shows at once).
    let reduceMotion: Bool
    /// Whether the glow gain and the blaze are capped (Reduce Flashing).
    let reduceFlashing: Bool
    /// What the controls show.
    let mirror: CrystalQuarryMirror = CrystalQuarryMirror()
    /// The GL scene.
    let scene: CrystalQuarryBoardScene = CrystalQuarryBoardScene()
    /// Every tier change with its reason, oldest first (the tier log, FR-R02G2403-004).
    private(set) var tierLog: [CrystalQuarryTierChange] = []
    /// The last snapshot drawn (tests, the description and the gestures), with the presentation state applied through
    /// the adapter (feature 534): the preview, the inspected cell and the orbit.
    private(set) var lastSnapshot: CrystalQuarrySceneSnapshot?
    /// The presenter's copy of the core, kept while the level and the play stay the same, that carries the lift
    /// state (the commit's presentation time) across frames (see the file header).
    private var liftCore: CrystalQuarryExperienceCore?
    /// The gesture controller (feature 534): strokes, piece taps and presses, gem and bedrock taps, double taps and
    /// orbits.
    private(set) var gestures: CrystalQuarryGestureController = CrystalQuarryGestureController()
    /// The camera's orbit, clamped (feature 534; presentation only; passed with every pointer event).
    private(set) var orbit: CrystalQuarryViewOrbit = .authored
    /// The refused actions and strokes with their bare code and level number, oldest first, at most
    /// ``refusalLogLimit`` (feature 534; on the device only).
    private(set) var refusalLog: [CrystalQuarryRefusalEntry] = []
    /// The host's core last drawn or described (without presentation state; feature 534).
    private var lastCore: CrystalQuarryExperienceCore?
    /// The presentation time of the last frame drawn, seconds (feature 534: a refreshed snapshot keeps it).
    private var lastTime: Double = 0
    /// The level number of the play last followed (feature 534: a new one is a new play).
    private var followedLevel: Int?

    /// What a presented core depends on (feature 534): the host's core (its `==` compares the level and the play) and
    /// the presentation state.
    private struct PresentationKey: Equatable {
        /// The host's core.
        let core: CrystalQuarryExperienceCore
        /// The previewed kernel actions.
        let preview: [CrystalQuarryAction]?
        /// The inspected cell.
        let inspected: CrystalQuarryCell?
        /// The orbit.
        let orbit: CrystalQuarryViewOrbit
    }

    /// The last presented core with its key (feature 534): the preview's kernel apply runs once per change, not per
    /// frame.
    private var presentedCache: (key: PresentationKey, core: CrystalQuarryExperienceCore)?

    /// The frame probes' points (fractions of the view, origin top left): the upper left and upper right corners.
    static let probePoints: [(name: String, x: Double, y: Double)] = [
        ("backdrop-top-left", 0.02, 0.02),
        ("backdrop-top-right", 0.98, 0.02),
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

    /// The presentation time of the frame that first showed the current commit (the start of the rise); nil while
    /// playing, before that frame, with the lift settled, or under Reduce Motion before a commit was drawn.
    var liftStart: Double? { liftCore?.committedAt }

    /// The quality levels drawn, richest first: the names of the Core's `qualityProfile` (`level-0` ... `level-2`, the
    /// names of `CrystalQuarryTier.all`), as many as the Core's `qualityTiers`.
    var qualityLevels: [String] {
        var names: [String] = []
        for tier in 0..<Core.qualityTiers { names.append(CrystalQuarryTier.of(tier).name) }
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

    /// Follows `core`'s play in the mirror when it changed. A new play (an opening, `level.next`, reset or restore:
    /// another level number, or records that do not extend the followed ones) returns the preview, the inspection and
    /// the orbit to their defaults (feature 534), as the adapter's own reset does.
    private func follow(_ core: CrystalQuarryExperienceCore) {
        lastCore = core
        let previous: CrystalQuarryPlay? = mirror.play
        let changed: Bool = previous != core.play || mirror.levelNumber != core.levelNumber
            || followedLevel != core.levelNumber
        guard changed else { return }
        let fresh: Bool = Self.isNewPlay(previous, core.play, followedLevel: followedLevel,
                                         levelNumber: core.levelNumber)
        followedLevel = core.levelNumber
        mirror.levelNumber = core.levelNumber
        mirror.follow(core.play)
        if fresh { clearPresentation() }
    }

    /// Whether `next` (of level `levelNumber`) is a new play after `previous` (of level `followedLevel`): no play was
    /// followed, the level number changed, or `next`'s records do not extend `previous`'s (a reset or a restore; the
    /// records are append-only, undo and redo included).
    static func isNewPlay(_ previous: CrystalQuarryPlay?, _ next: CrystalQuarryPlay, followedLevel: Int?,
                          levelNumber: Int) -> Bool {
        guard let previous, followedLevel == levelNumber else { return true }
        let old: [CrystalQuarryRecord] = previous.records
        let new: [CrystalQuarryRecord] = next.records
        guard new.count >= old.count else { return true }
        return !new.starts(with: old)
    }

    /// Returns the preview, the inspection and the orbit to their defaults and cancels a gesture in progress (feature
    /// 534: a new play).
    private func clearPresentation() {
        mirror.clearPresentation()
        if gestures.state != .idle { gestures.cancel() }
        orbit = .authored
        refresh()
    }

    /// `core` with the presentation state applied through the adapter (feature 534): `setPreview` (the kernel's own
    /// preview of the actions) or `clearPreview`, `inspect` (none off the lattice) and `setOrbit` (clamped) or
    /// `resetView`. A copy: the host's core, its digest and its save do not change. Cached while nothing it reads
    /// changes.
    private func presented(_ core: CrystalQuarryExperienceCore) -> CrystalQuarryExperienceCore {
        let key: PresentationKey = PresentationKey(core: core, preview: mirror.preview, inspected: mirror.inspectedCell,
                                                   orbit: orbit)
        if let cached = presentedCache, cached.key == key { return cached.core }
        var copy: CrystalQuarryExperienceCore = core
        if let actions = mirror.preview {
            copy.setPreview(actions)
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

    /// `snapshot` (of the lift copy, the same level and play) with the presentation state of `shown` (feature 534).
    private static func decorated(_ snapshot: CrystalQuarrySceneSnapshot,
                                  _ shown: CrystalQuarryExperienceCore) -> CrystalQuarrySceneSnapshot {
        snapshot.previewing(shown.previewed).inspecting(shown.inspected).orbiting(shown.orbit)
    }

    /// Takes what the adapter made of the presentation state into the presenter and the mirror (feature 534): the
    /// inspection (none off the lattice), the orbit (clamped) and the preview in words.
    private func absorb(_ shown: CrystalQuarryExperienceCore) {
        if mirror.inspectedCell != shown.inspected { mirror.inspectedCell = shown.inspected }
        if orbit != shown.orbit { orbit = shown.orbit }
        let orbited: Bool = !orbit.isAuthored
        if mirror.orbited != orbited { mirror.orbited = orbited }
        var label: String?
        if let preview = shown.previewed {
            let left: Int = shown.play.actionsLeft - CrystalQuarryMirror.spent(preview.actions)
            label = CrystalQuarryMirror.previewText(preview, level: shown.play.level, actionsLeft: left)
        }
        if mirror.previewLabel != label { mirror.previewLabel = label }
    }

    /// Re-applies the presentation state to the last core seen, so tests, the description and the next gesture read
    /// it (feature 534). The last snapshot is replaced only once a frame was drawn (the probes and the gestures wait
    /// for the first frame); it keeps the last frame's time and the lift copy's lift fraction.
    private func refresh() {
        guard let base = lastCore else { return }
        let shown: CrystalQuarryExperienceCore = presented(base)
        absorb(shown)
        guard lastSnapshot != nil else { return }
        let lift: CrystalQuarryExperienceCore = liftCopy(of: base)
        lastSnapshot = Self.decorated(lift.snapshot(time: lastTime, reduceMotion: reduceMotion), shown)
    }

    /// The presenter's lift copy of `core`: the kept copy while its level number and play equal `core`'s, else
    /// `core` itself (which then becomes the kept copy).
    private func liftCopy(of core: CrystalQuarryExperienceCore) -> CrystalQuarryExperienceCore {
        if let kept = liftCore, kept == core { return kept }
        return core
    }

    /// Draws `core` at host tier `tier`, logging tier changes; notes the frame on the lift copy (see the header). The
    /// drawn snapshot carries the presentation state (feature 534): the preview, the inspected cell and the orbit.
    func draw(_ core: CrystalQuarryExperienceCore, tier: Int, context: RenderContext, frame: FrameInfo) throws {
        let drawn: CrystalQuarryTier = CrystalQuarryTier.of(tier)
        if tierLog.last?.tier != drawn.index {
            let reason: String = tierLog.isEmpty ? "first frame" : "quality controller changed the tier"
            tierLog.append(CrystalQuarryTierChange(tier: drawn.index, reason: reason))
        }
        follow(core)
        let time: Double = frame.time.isFinite ? max(0, frame.time) : 0
        lastTime = time
        let shown: CrystalQuarryExperienceCore = presented(core)
        absorb(shown)
        var lift: CrystalQuarryExperienceCore = liftCopy(of: core)
        let snapshot: CrystalQuarrySceneSnapshot =
            Self.decorated(lift.snapshot(time: time, reduceMotion: reduceMotion), shown)
        lift.noteShown(time: time)
        liftCore = lift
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

    /// The frame probes of the frame last drawn: the upper left and upper right corners (``probePoints``), outside the
    /// slab, the lifted pieces, the sparkle, the gauge, the pips and the actions bars (the camera fits the scene's box,
    /// z up to 2.1, inside a 6 % margin per side), are `dark` (the quarry high end of the backdrop) once a snapshot was
    /// drawn by the real scene; none otherwise.
    func probes(_ core: CrystalQuarryExperienceCore) -> [FrameProbe] {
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

    /// The state in words; also refreshes the mirror. Since feature 534 it ends with the preview in words, the
    /// inspected cell's words ("Inspected " and the kernel's cell description) and the last explanation or refusal.
    func describe(_ core: CrystalQuarryExperienceCore) -> String {
        let play: CrystalQuarryPlay = core.play
        let level: CrystalQuarryLevel = play.level
        follow(core)
        refresh()
        mirror.levelNumber = core.levelNumber
        mirror.actionsLeft = play.actionsLeft
        mirror.budget = level.budget
        mirror.tutorialText = level.tutorial ? Self.tutorial : nil
        var targets: Int = 0
        for node in level.nodes where node.kind == .target { targets += 1 }
        mirror.targetLabel = "Level: \(level.width) x \(level.height) slab, \(level.seeds.count) chunks, "
            + "\(level.bedrock.count) bedrock, \(level.planes.count) planes, \(level.nodes.count) gems of which "
            + "\(targets) targets, \(level.seams.count) seams, energy \(level.energy), \(level.budget) actions"
        let measure: String = level.progressDescription(report: play.report, actionsLeft: play.actionsLeft)
        mirror.measureLabel = measure
        var text: String = "Crystal Quarry level \(core.levelNumber). "
        text += measure + ". "
        let won: Bool = play.stage == .won || (play.stage == .result && play.failure == nil)
        let failed: Bool = play.stage == .failed || play.stage == .result
        if won {
            text += "The slate parted and every target gem is exposed."
            mirror.status = "Won"
            mirror.failureText = nil
        } else if failed {
            let reason: String = CrystalQuarryMirror.failureText(play.failure, level: level) ?? "The commit failed."
            text += reason
            mirror.status = "Failed: " + reason
            mirror.failureText = reason
        } else {
            var planned: Bool = false
            for record in play.records where record.kind != .begin && record.kind != .dismissTutorial {
                planned = true
            }
            mirror.status = planned ? "Planning" : "Ready"
            mirror.failureText = nil
        }
        var extras: [String] = []
        if let preview = mirror.previewLabel { extras.append(preview) }
        if let inspected = mirror.inspectedLabel { extras.append("Inspected " + inspected) }
        if let message = mirror.message { extras.append(message) }
        for extra in extras {
            if !text.hasSuffix(" ") { text += " " }
            text += extra.hasSuffix(".") ? extra : extra + "."
        }
        return text
    }

    /// The control panel: every kernel control sends through ``send(_:_:port:)`` (refusals shown and logged); "Inspect
    /// at cursor", "Inspect: none" and "Reset view" reach the presenter (feature 534).
    func makeControls(_ port: ExperienceActionPort) -> AnyView {
        AnyView(CrystalQuarryControls(port: port, mirror: mirror,
                                      sendAction: { [weak self] (control: String, values: [Double]) in
                                          self?.send(control, values, port: port)
                                      },
                                      inspectAtCursor: { [weak self] in
                                          self?.inspectAtCursor()
                                      },
                                      inspect: { [weak self] (cell: CrystalQuarryCell?) in
                                          self?.inspect(cell)
                                      },
                                      resetView: { [weak self] in
                                          self?.resetView()
                                      }))
    }

    // MARK: Gestures and presentation (feature 534)

    /// The gesture controller's state (diagnostics, FR-R02G2404-013).
    var gestureState: CrystalQuarryGestureController.State { gestures.state }

    /// The previewed kernel actions, if any (diagnostics).
    var previewChange: [CrystalQuarryAction]? { mirror.preview }

    /// The preview drawn, with the kernel's judgement, if any (diagnostics).
    var preview: CrystalQuarryPreview? { lastSnapshot?.preview }

    /// The inspected cell, if any (diagnostics).
    var inspectedCell: CrystalQuarryCell? { mirror.inspectedCell }

    /// The canvas gestures select planes, split pieces and lift or unlift them; the preview, the inspection and the
    /// orbit are presentation state.
    var gestureActions: Set<String> { ["plane.select", "cell.split", "cell.lift", "cell.unlift"] }

    /// The native controls send every declared control.
    var nativeActions: Set<String> { Set(Core.actionIDs) }

    /// Routes a canvas touch through the gesture controller with the drawn snapshot, the view size in points and the
    /// orbit, and applies what it returns, in order: a kernel action through ``send(_:_:port:)`` (one each; the preview
    /// is dropped), an inspection, a preview (judged by the adapter and drawn), an orbit, a reset view and an
    /// explanation to the mirror's message (a refused stroke's code also to the refusal log). A finished, orbiting or
    /// cancelled gesture leaves no preview. Nothing happens before the first frame is drawn.
    func pointer(_ event: PointerEvent, viewSize: Vec2, port: ExperienceActionPort) {
        guard let drawn = lastSnapshot else { return }
        let actions: [CrystalQuarryGestureAction] = gestures.handle(event, viewSize: viewSize, snapshot: drawn,
                                                                    orbit: orbit)
        for action in actions { apply(action, port: port) }
        let state: CrystalQuarryGestureController.State = gestures.state
        if state == .idle || state == .orbiting || state == .cancelled { mirror.preview = nil }
        refresh()
    }

    /// Applies one gesture action (see ``pointer(_:viewSize:port:)``).
    private func apply(_ action: CrystalQuarryGestureAction, port: ExperienceActionPort) {
        switch action {
        case let .send(control, values):
            mirror.preview = nil
            send(control, values, port: port)
        case let .inspect(cell):
            mirror.inspectedCell = cell
        case let .preview(actions):
            mirror.preview = actions
        case .clearPreview:
            mirror.preview = nil
        case let .orbit(turned):
            orbit = turned.clamped()
        case .resetView:
            orbit = .authored
        case let .explain(reason):
            mirror.message = reason
            if let code = CrystalQuarryMirror.strokeRefusalCode(reason) { log(code) }
        }
    }

    /// Cancels the touches in progress (suspension): nothing is sent and the preview disappears.
    func cancelPointers() {
        gestures.cancel()
        mirror.preview = nil
        refresh()
    }

    /// "Inspect at cursor": inspects the panel's cursor cell (presentation only, nothing is sent).
    func inspectAtCursor() {
        inspect(mirror.cursor)
    }

    /// Inspects `cell`, or clears the inspection with nil ("Inspect: none") or a cell off the lattice (presentation
    /// only).
    func inspect(_ cell: CrystalQuarryCell?) {
        mirror.inspectedCell = cell
        refresh()
    }

    /// Returns the camera to the authored view ("Reset view"; presentation only).
    func resetView() {
        orbit = .authored
        refresh()
    }

    /// Keeps the bare `code` with the current level number in ``refusalLog`` (at most ``refusalLogLimit`` entries).
    private func log(_ code: String) {
        let level: Int = lastCore?.levelNumber ?? mirror.levelNumber
        refusalLog.append(CrystalQuarryRefusalEntry(code: CrystalQuarryMirror.bareCode(code), levelNumber: level))
        if refusalLog.count > Self.refusalLogLimit {
            refusalLog.removeFirst(refusalLog.count - Self.refusalLogLimit)
        }
    }

    /// Sends `control` with `values`, shows a refusal in words in the panel and logs its bare code with the level
    /// number; an accepted action leaves no message.
    @discardableResult
    func send(_ control: String, _ values: [Double], port: ExperienceActionPort) -> ActionResult {
        // Cleared first, so the description the shell takes after an accepted action carries no stale message.
        mirror.message = nil
        let result: ActionResult = port.send(control, values)
        if !result.isAccepted {
            mirror.message = CrystalQuarryMirror.refusalMessage(code: result.code)
            log(result.code)
        }
        refresh()
        return result
    }
}
#endif
