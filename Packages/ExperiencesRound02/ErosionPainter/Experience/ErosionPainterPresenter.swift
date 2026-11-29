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
#if os(iOS)
import ErosionPainterCore
import Foundation
import SwiftUI
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreRendering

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
    /// The last snapshot drawn (tests and the description).
    private(set) var lastSnapshot: ErosionPainterSceneSnapshot?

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

    /// Follows `core`'s play and presentation in the mirror when they changed.
    private func follow(_ core: ErosionPainterExperienceCore) {
        if mirror.play != core.play || mirror.shownEpoch != core.shownEpoch || mirror.levelNumber != core.levelNumber {
            mirror.levelNumber = core.levelNumber
            mirror.follow(core.play, shownEpoch: core.shownEpoch)
        }
    }

    /// Draws `core` at host tier `tier`, logging tier changes.
    func draw(_ core: ErosionPainterExperienceCore, tier: Int, context: RenderContext, frame: FrameInfo) throws {
        let drawn: ErosionPainterTier = ErosionPainterTier.of(tier)
        if tierLog.last?.tier != drawn.index {
            let reason: String = tierLog.isEmpty ? "first frame" : "quality controller changed the tier"
            tierLog.append(ErosionPainterTierChange(tier: drawn.index, reason: reason))
        }
        follow(core)
        let time: Double = frame.time.isFinite ? max(0, frame.time) : 0
        let snapshot: ErosionPainterSceneSnapshot = core.snapshot(time: time)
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

    /// The state in words; also refreshes the mirror.
    func describe(_ core: ErosionPainterExperienceCore) -> String {
        let play: ErosionPainterPlay = core.play
        let level: ErosionPainterLevel = play.level
        follow(core)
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
        return text
    }

    /// The control panel.
    func makeControls(_ port: ExperienceActionPort) -> AnyView {
        AnyView(ErosionPainterControls(port: port, mirror: mirror))
    }
}
#endif
