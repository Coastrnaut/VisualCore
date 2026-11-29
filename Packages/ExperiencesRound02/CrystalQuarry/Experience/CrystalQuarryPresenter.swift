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
#if os(iOS)
import CrystalQuarryCore
import Foundation
import SwiftUI
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreRendering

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

/// The presenter of Crystal Quarry.
@MainActor
final class CrystalQuarryPresenter: ExperiencePresenter {
    /// The pure core this presenter draws.
    typealias Core = CrystalQuarryExperienceCore

    /// The tutorial shown on levels that have one (presentation, not a kernel stage).
    static let tutorial: String = "Select a cleavage plane and split pieces of the slab along it, mark pieces to "
        + "lift, then commit: every target gem must be exposed, no split may cross a critical seam or run out of "
        + "energy, no lifted piece may carry a critical gem and every remaining piece must stay supported."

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
    /// The last snapshot drawn (tests and the description).
    private(set) var lastSnapshot: CrystalQuarrySceneSnapshot?
    /// The presenter's copy of the core, kept while the level and the play stay the same, that carries the lift
    /// state (the commit's presentation time) across frames (see the file header).
    private var liftCore: CrystalQuarryExperienceCore?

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

    /// Follows `core`'s play in the mirror when it changed.
    private func follow(_ core: CrystalQuarryExperienceCore) {
        if mirror.play != core.play || mirror.levelNumber != core.levelNumber {
            mirror.levelNumber = core.levelNumber
            mirror.follow(core.play)
        }
    }

    /// The presenter's lift copy of `core`: the kept copy while its level number and play equal `core`'s, else
    /// `core` itself (which then becomes the kept copy).
    private func liftCopy(of core: CrystalQuarryExperienceCore) -> CrystalQuarryExperienceCore {
        if let kept = liftCore, kept == core { return kept }
        return core
    }

    /// Draws `core` at host tier `tier`, logging tier changes; notes the frame on the lift copy (see the header).
    func draw(_ core: CrystalQuarryExperienceCore, tier: Int, context: RenderContext, frame: FrameInfo) throws {
        let drawn: CrystalQuarryTier = CrystalQuarryTier.of(tier)
        if tierLog.last?.tier != drawn.index {
            let reason: String = tierLog.isEmpty ? "first frame" : "quality controller changed the tier"
            tierLog.append(CrystalQuarryTierChange(tier: drawn.index, reason: reason))
        }
        follow(core)
        let time: Double = frame.time.isFinite ? max(0, frame.time) : 0
        var lift: CrystalQuarryExperienceCore = liftCopy(of: core)
        let snapshot: CrystalQuarrySceneSnapshot = lift.snapshot(time: time, reduceMotion: reduceMotion)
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

    /// The state in words; also refreshes the mirror.
    func describe(_ core: CrystalQuarryExperienceCore) -> String {
        let play: CrystalQuarryPlay = core.play
        let level: CrystalQuarryLevel = play.level
        follow(core)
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
        return text
    }

    /// The control panel.
    func makeControls(_ port: ExperienceActionPort) -> AnyView {
        AnyView(CrystalQuarryControls(port: port, mirror: mirror))
    }
}
#endif
