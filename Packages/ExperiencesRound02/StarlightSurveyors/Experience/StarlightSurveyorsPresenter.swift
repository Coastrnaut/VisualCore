// StarlightSurveyorsPresenter — feature 543 (R02-G25-03) T-R02G2503-005 (agent C; FR-R02G2503-003, 004, 005, 007,
// 010; clarifications Q3, Q4, Q5; research R11). Draws the adapter's immutable snapshot with
// `StarlightSurveyorsInstrumentScene` at the host's quality tier (tier n is the catalog's `level-n`, richest first; the
// levels are the Core's `qualityProfile` names, the names of `StarlightSurveyorsTier.all`), keeps a log of every tier
// change with its reason, stills the twinkle, the sparkle, the stardust and the ray pulse under Reduce Motion
// (`u_motion` 0) and caps the glow and the constellations' blaze under Reduce Flashing (the glow gain per tier:
// level-0 1.5, level-1 1.0, level-2 none; the cap 0.5).
//
// The crystal fraction (research R11) is presentation state: the host hands the presenter the engine's core by value,
// so the presenter keeps its own copy of it (`crystalCore`) while the level and the play stay the same, asks that copy
// for the snapshot at the frame's time and then calls its `noteShown(time:)`, so the first frame after a won commit is
// drawn at f = 0 and the constellations crystallize over the next 0.5 s; any change of the play (undo, redo,
// `level.next`, reset, restore) replaces the copy. The engine's state and digest never see it. Under Reduce Motion the
// snapshot of a won play has f = 1 at once.
//
// The tutorial of the first levels is shown in words, as presentation, not as a kernel stage. A refused action is
// shown in words. A memory warning releases the GPU objects; the next frame rebuilds them. The presenter only reads
// the core: no drawing result reaches the kernel (renderer purity). Its probes (two backdrop corners) let the
// verification runner check a frame (the round-two X gates require them): the two upper corners (0.02, 0.02) and
// (0.98, 0.02), class `dark` (both ink colours have Rec. 709 luma below 40 of 255 and nothing is drawn above
// z = 2.45 or inside the camera's 5 % margin). Modelled on `CrystalQuarryPresenter` (feature 533, as recorded at
// R02-G24-03).
#if os(iOS)
import Foundation
import StarlightSurveyorsCore
import SwiftUI
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreRendering

/// What the controls show: the latest state the presenter described.
@MainActor
@Observable
final class StarlightSurveyorsMirror {
    /// The level number (1 ... 100).
    var levelNumber: Int = 1
    /// The actions left.
    var actionsLeft: Int = 0
    /// The action budget.
    var budget: Int = 0
    /// A one-line status: "Ready", "Aligning", "Won" or "Failed: " and the failure in words.
    var status: String = ""
    /// The failure in words, if the commit failed.
    var failureText: String?
    /// The progress in words (the kernel's progress description).
    var measureLabel: String = ""
    /// The level in words.
    var targetLabel: String = ""
    /// The text line: the kernel's words for the next checkpoint's pairs, or for every checkpoint after a commit.
    var textLine: String = ""
    /// The tutorial in words on levels that have one; nil otherwise.
    var tutorialText: String?
    /// The play followed (a copy; never sent anywhere).
    var play: StarlightSurveyorsPlay?
    /// The text of the last refused change, if any.
    var message: String?

    /// The turnable gimbals of the followed play's level as axis numbers (0 x, 1 y, 2 z), in order; none while no
    /// play is followed. The panel shows Turn buttons for these gimbals only.
    var turnableAxes: [Int] {
        guard let play else { return [] }
        var axes: [Int] = []
        for axis in play.level.turnable { axes.append(axis.rawValue) }
        return axes.sorted()
    }

    /// The followed play's pose in the kernel's words ("x 30°, y −15°, z 0°, zoom 2.5×"), or "no pose".
    var poseLabel: String {
        guard let play else { return "no pose" }
        return play.pose.words
    }

    /// The checkpoints locked in words: "1 of 3 checkpoints locked", or "no checkpoint".
    var lockLabel: String {
        guard let play else { return "no checkpoint" }
        return "\(play.locks.count) of \(play.level.checkpoints.count) checkpoints locked"
    }

    /// The angle of gimbal `axis` (0 x, 1 y, 2 z) of the followed play in 5° steps, or 0.
    func angle(_ axis: Int) -> Int {
        guard let play, let gimbal = StarlightSurveyorsAxis(rawValue: axis) else { return 0 }
        return play.pose.angle(gimbal)
    }

    /// The name of gimbal `axis` in upper case for a button: "X", "Y" or "Z".
    static func axisName(_ axis: Int) -> String {
        switch axis {
        case 0: return "X"
        case 1: return "Y"
        default: return "Z"
        }
    }

    /// Takes the new `play` and the text line.
    func follow(_ play: StarlightSurveyorsPlay) {
        self.play = play
        textLine = Self.lineText(play)
    }

    /// The text line of `play` in the kernel's words: after a failed commit its failure; after a won commit every
    /// locked checkpoint's pairs; while playing the next checkpoint's pairs (the preview) and any bright star glaring
    /// through one of its lenses; "every checkpoint is locked" when nothing is previewed.
    static func lineText(_ play: StarlightSurveyorsPlay) -> String {
        let level: StarlightSurveyorsLevel = play.level
        if let failure = play.failure, play.stage == .failed || play.stage == .result {
            return level.failureDescription(failure)
        }
        var parts: [String] = []
        if play.stage == .won || play.stage == .result {
            for checkpoint in play.report.checkpoints {
                for pair in checkpoint.pairs { parts.append(level.pairDescription(pair)) }
            }
            return parts.isEmpty ? "every checkpoint holds its stars" : parts.joined(separator: "; ")
        }
        guard let preview = play.report.preview else { return "every checkpoint is locked: commit" }
        for pair in preview.pairs { parts.append(level.pairDescription(pair)) }
        var glaring: [Int] = []
        for glare in preview.glare where !glaring.contains(glare.lens) {
            glaring.append(glare.lens)
            parts.append(level.lensDescription(glare.lens, pose: play.pose, locks: play.locks))
        }
        return parts.joined(separator: "; ")
    }

    /// A failure in words, naming what the kernel's reason names (the level's failure description, first letter in
    /// upper case, with a full stop); nil without a failure.
    static func failureText(_ failure: StarlightSurveyorsFailure?, level: StarlightSurveyorsLevel) -> String? {
        guard let failure else { return nil }
        return level.failureDescription(failure).capitalizedFirst + "."
    }

    /// The prefix the engine puts before a rule's code in an action result's code.
    static let rulePrefix: String = "action.rule."

    /// A refused action's reason code in words: the rule's code (`r02-g25....`), with or without the engine's
    /// `action.rule.` prefix (an action result's code carries it).
    static func refusalText(code: String) -> String {
        let rule: String = code.hasPrefix(rulePrefix) ? String(code.dropFirst(rulePrefix.count)) : code
        switch rule {
        case "r02-g25.stage": return "the level is over: undo a failed commit or go to the next level"
        case "r02-g25.action": return "that cannot be done here (a fixed gimbal, gimbal y at its limit, no wider or "
            + "narrower zoom, every checkpoint already locked, none locked), or there is nothing to undo or redo"
        case "r02-g25.budget": return "no actions are left: unlock, undo a turn or zoom, or commit"
        case "r02-g25.stale": return "the play changed before the action arrived"
        case "r02-g25.level": return "the next level could not be made"
        case "r02-g25.generation": return "the next level could not be made"
        case StarlightSurveyorsExperienceRule.notWhole: return "the gimbal and the step must be whole numbers"
        case StarlightSurveyorsExperienceRule.step: return "a turn or a zoom needs a step of one up or one down"
        default: return "that action is not available now"
        }
    }
}

private extension String {
    /// The string with its first letter in upper case.
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}

/// One entry of the tier log: the tier drawn and why it changed.
struct StarlightSurveyorsTierChange: Equatable {
    /// The tier drawn from then on (0 ... 2).
    let tier: Int
    /// Why the tier changed.
    let reason: String
}

/// The presenter of Starlight Surveyors.
@MainActor
final class StarlightSurveyorsPresenter: ExperiencePresenter {
    /// The pure core this presenter draws.
    typealias Core = StarlightSurveyorsExperienceCore

    /// The tutorial shown on levels that have one (presentation, not a kernel stage).
    static let tutorial: String = "Turn the observatory's gimbals in 5° steps and change its zoom until every "
        + "required star lands inside its lens, lock that pose for the checkpoint, and do the same for every "
        + "checkpoint; then commit. No required star may fall behind the near depth or off the viewport, and no "
        + "bright star may glare through a lens."

    /// Whether Reduce Motion is on (the twinkle, the sparkle, the stardust and the ray pulse stand still; a won
    /// commit's crystal shows at once).
    let reduceMotion: Bool
    /// Whether the glow gain and the blaze are capped (Reduce Flashing).
    let reduceFlashing: Bool
    /// What the controls show.
    let mirror: StarlightSurveyorsMirror = StarlightSurveyorsMirror()
    /// The GL scene.
    let scene: StarlightSurveyorsInstrumentScene = StarlightSurveyorsInstrumentScene()
    /// Every tier change with its reason, oldest first (the tier log, FR-R02G2503-004).
    private(set) var tierLog: [StarlightSurveyorsTierChange] = []
    /// The last snapshot drawn (tests and the description).
    private(set) var lastSnapshot: StarlightSurveyorsSceneSnapshot?
    /// The presenter's copy of the core, kept while the level and the play stay the same, that carries the crystal
    /// state (the won commit's presentation time) across frames (see the file header).
    private var crystalCore: StarlightSurveyorsExperienceCore?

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

    /// The tests' seam: before `setup`, replaces the instrument program's fragment source with one that does not
    /// compile.
    func breakInstrumentShader() {
        scene.instrumentFragment = "this is not a shader;"
    }

    /// Why the scene draws its fallback; nil while the programs work.
    var fallbackReason: String? { scene.fallbackReason }

    /// The presentation time of the frame that first showed the current won commit (the start of the crystal); nil
    /// while playing, after a failed commit, before that frame, or under Reduce Motion.
    var crystalStart: Double? { crystalCore?.committedAt }

    /// The quality levels drawn, richest first: the names of the Core's `qualityProfile` (`level-0` ... `level-2`,
    /// the names of `StarlightSurveyorsTier.all`), as many as the Core's `qualityTiers`.
    var qualityLevels: [String] {
        var names: [String] = []
        for tier in 0..<Core.qualityTiers { names.append(StarlightSurveyorsTier.of(tier).name) }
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
    private func follow(_ core: StarlightSurveyorsExperienceCore) {
        if mirror.play != core.play || mirror.levelNumber != core.levelNumber {
            mirror.levelNumber = core.levelNumber
            mirror.follow(core.play)
        }
    }

    /// The presenter's crystal copy of `core`: the kept copy while it equals `core` (the same level number and
    /// play), else `core` itself (which then becomes the kept copy).
    private func crystalCopy(of core: StarlightSurveyorsExperienceCore) -> StarlightSurveyorsExperienceCore {
        if let kept = crystalCore, kept == core { return kept }
        return core
    }

    /// Draws `core` at host tier `tier`, logging tier changes; notes the frame on the crystal copy (see the header).
    func draw(_ core: StarlightSurveyorsExperienceCore, tier: Int, context: RenderContext, frame: FrameInfo) throws {
        let drawn: StarlightSurveyorsTier = StarlightSurveyorsTier.of(tier)
        if tierLog.last?.tier != drawn.index {
            let reason: String = tierLog.isEmpty ? "first frame" : "quality controller changed the tier"
            tierLog.append(StarlightSurveyorsTierChange(tier: drawn.index, reason: reason))
        }
        follow(core)
        let time: Double = frame.time.isFinite ? max(0, frame.time) : 0
        var crystal: StarlightSurveyorsExperienceCore = crystalCopy(of: core)
        let snapshot: StarlightSurveyorsSceneSnapshot = crystal.snapshot(time: time, reduceMotion: reduceMotion)
        crystal.noteShown(time: time)
        crystalCore = crystal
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

    /// The frame probes of the frame last drawn: the upper left and upper right corners (``probePoints``), outside
    /// the instrument, the sky anchors, the sparkle, the stardust and the gauges (the camera fits the scene's box,
    /// z up to 2.45, inside a 5 % margin per side, and no mote lies in the outer tenth of the frame), are `dark` (the
    /// ink high end of the backdrop) once a snapshot was drawn by the real scene; none otherwise.
    func probes(_ core: StarlightSurveyorsExperienceCore) -> [FrameProbe] {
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

    /// Whether `play` was won: stage `won`, or the result shown without a failure.
    static func isWon(_ play: StarlightSurveyorsPlay) -> Bool {
        play.stage == .won || (play.stage == .result && play.failure == nil)
    }

    /// Whether `play` failed: stage `failed`, or the result shown with a failure.
    static func isFailed(_ play: StarlightSurveyorsPlay) -> Bool {
        play.stage == .failed || (play.stage == .result && play.failure != nil)
    }

    /// The state in words; also refreshes the mirror.
    func describe(_ core: StarlightSurveyorsExperienceCore) -> String {
        let play: StarlightSurveyorsPlay = core.play
        let level: StarlightSurveyorsLevel = play.level
        follow(core)
        mirror.levelNumber = core.levelNumber
        mirror.actionsLeft = play.actionsLeft
        mirror.budget = level.budget
        mirror.tutorialText = level.tutorial ? Self.tutorial : nil
        var designated: Int = 0
        var bright: Int = 0
        for star in level.stars {
            if star.kind == .designated { designated += 1 }
            if star.kind == .bright { bright += 1 }
        }
        var turnable: [String] = []
        for axis in level.turnable { turnable.append(axis.words) }
        mirror.targetLabel = "Level: \(level.stars.count) stars of which \(designated) designated and \(bright) "
            + "bright, \(level.lenses.count) lenses, \(level.checkpoints.count) checkpoints, near depth \(level.near), "
            + "\(level.zooms.count) zooms, turnable \(turnable.joined(separator: ", ")), \(level.budget) actions"
        let measure: String = level.progressDescription(pose: play.pose, report: play.report,
                                                        actionsLeft: play.actionsLeft)
        mirror.measureLabel = measure
        var text: String = "Starlight Surveyors level \(core.levelNumber). "
        text += measure + ". "
        if Self.isWon(play) {
            text += "Every required star lies inside its lens at every checkpoint."
            mirror.status = "Won"
            mirror.failureText = nil
        } else if Self.isFailed(play) {
            let reason: String = StarlightSurveyorsMirror.failureText(play.failure, level: level)
                ?? "The commit failed."
            text += reason
            mirror.status = "Failed: " + reason
            mirror.failureText = reason
        } else {
            var aligned: Bool = false
            for record in play.records where record.kind != .begin && record.kind != .dismissTutorial {
                aligned = true
            }
            mirror.status = aligned ? "Aligning" : "Ready"
            mirror.failureText = nil
        }
        return text
    }

    /// The control panel.
    func makeControls(_ port: ExperienceActionPort) -> AnyView {
        AnyView(StarlightSurveyorsControls(port: port, mirror: mirror))
    }
}
#endif
