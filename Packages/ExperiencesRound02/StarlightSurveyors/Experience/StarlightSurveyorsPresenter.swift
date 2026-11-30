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
// The tutorial of the first levels is shown in words (since feature 545 the Core's tutorial step). A refused action is
// shown in words. A memory warning releases the GPU objects; the next frame rebuilds them. The presenter only reads
// the core: no drawing result reaches the kernel (renderer purity). Its probes (two backdrop corners) let the
// verification runner check a frame (the round-two X gates require them): the two upper corners (0.02, 0.02) and
// (0.98, 0.02), class `dark` (both ink colours have Rec. 709 luma below 40 of 255 and nothing is drawn above
// z = 2.45 or inside the camera's 5 % margin). Modelled on `CrystalQuarryPresenter` (feature 533, as recorded at
// R02-G24-03).
//
// Feature 544 (R02-G25-04) T-R02G2504-006 (agent C; FR-R02G2504-001 … 006, 008, 009, 011, 013, 014, 015; clarifications
// Q2–Q4; research R9, R10, R14, R15, R18, R20): touches on the canvas reach the presenter through the shell's
// `handlePointer` (`pointer(_:viewSize:port:)`) and are routed through `StarlightSurveyorsGestureController` with the
// drawn snapshot, the view size in points and the presenter's view orbit. The presenter owns the presentation state
// (the previewed single steps, the grabbed ring, the inspected target and the orbit) and applies it through the
// adapter: a copy of the host's core gets `setPreview` (the kernel's own preview, `StarlightSurveyorsPlay.apply` on a
// copy of the play, stopping at the first refusal) or `clearPreview`, `grab`, `inspect` and `setOrbit` (or
// `resetView`), and every frame draws the crystal copy's snapshot carrying that copy's preview, grabbed ring,
// inspection and orbit, so the scene draws the ghost ring, the hollow previewed stars, the outlines and the orbit
// camera the picker reads. The copy never reaches the host: the host's core, its digest and its save do not change.
// Kernel actions are sent one at a time through ``StarlightSurveyorsPresenter/send(_:_:port:)`` (one record per step);
// a send the engine refuses drops the remaining sends of the same gesture (and the controller's own refusal words,
// replaced by the engine's), is shown in words and logged. Every refusal — a send the engine refused, or a gesture the
// controller released on a refusal (its explanation ends with the reason code in parentheses) — is kept in the refusal
// log with its bare reason code and the level number (at most 64 entries, oldest dropped; never leaves the device). A
// new play (an opening, `level.next`, reset or restore) returns the preview, the grabbed ring, the inspection and the
// orbit to their defaults (``StarlightSurveyorsPresenter/resetPresentation()``), as the adapter does. The panel's
// Inspect buttons (``StarlightSurveyorsPresenter/inspect(_:)``), "Inspect: none" and "Reset view" are presentation
// only. The gesture state, grabbed ring, swept angle and steps, preview, inspection and orbit are exposed for
// diagnostics; the mirror names the preview (`previewLabel`) and the inspection (`inspectedLabel`) in words, so no cue
// is carried by colour alone. Modelled on `CrystalQuarryPresenter` (feature 534, T-R02G2404-006).
//
// Feature 545 (R02-G25-05) T-R02G2505-005 (FR-R02G2505-001 … 006, 008, 009, 010; clarifications Q1 … Q5; research R12,
// R14, R15) adds teaching and progression to the panel: the tutorial instruction (`core.tutorial.text` until the step
// is `done`, replacing the presenter's single tutorial sentence, which is kept only as a name); the hint at its current
// level (`showHint()`, "Hint": each press raises the level 1 → 2 → 3; any change of the play — an accepted action, an
// unlock included, undo, redo, an opening, a level or a mode — hides it, so the next press shows level 1), its three
// texts searched once per play by the nonisolated ``StarlightSurveyorsPresenter/hintTexts(_:certified:)`` in a
// detached task with a generation counter raised by every new search and every hidden hint (a finished search owns the
// hint only when its generation is current and its play equals the presenter's), "Finding a hint…" meanwhile; hints
// never send an action; the failure explanation (`StarlightSurveyorsFailureExplanation(play:)`) in the panel's
// `failure` row in place of the mirror's short `failureText`, which stays the status line; the mode, the open levels,
// the band ("Band b of 5"), the goal ("Win in at most k turns and zooms for 3 stars", k the certified length) and the
// best stars ("Best: s of 3 stars" or "Best: not won yet"). The description includes them. The daily level is asked
// for with today's local calendar date read here (`playDaily(port:date:)`, `mode.daily [year, month, day]`); the date
// never leaves the device and the core never reads a clock. A refused `level.select` ("that level is not open yet: win
// the level before it"), `level.next` with no next open level ("there is no next open level", both `r02-g25.locked`)
// and an impossible date (`r02-g25.date`: "that date does not exist") read in words and are logged by code like every
// refusal. The gesture wiring of feature 544 is unchanged. Modelled on `CrystalQuarryPresenter` (feature 535,
// T-R02G2405-005).
#if os(iOS)
import Foundation
import StarlightSurveyorsCore
import SwiftUI
import VisualCoreExperience
import VisualCoreExperienceHost
import VisualCoreMath
import VisualCoreRendering
import VisualCoreScenes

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
    /// The tutorial instruction of the current step (`core.tutorial.text`, feature 545); nil once the step is `done`.
    var tutorialText: String?
    /// The play followed (a copy; never sent anywhere).
    var play: StarlightSurveyorsPlay?
    /// The text of the last refused change, if any; since feature 544 also why a gesture did nothing.
    var message: String?
    /// The single kernel steps a gesture previews, if any (feature 544; presentation only).
    var preview: [StarlightSurveyorsAction]?
    /// The preview in words (the pose, checkpoints and actions left after the accepted steps, the next checkpoint's
    /// pairs, and the refusal that stopped it); nil without a preview (feature 544).
    var previewLabel: String?
    /// The grabbed ring's axis while a turn is held (feature 544; presentation only).
    var grabbed: StarlightSurveyorsAxis?
    /// The inspected target, if any (feature 544; presentation only).
    var inspected: StarlightSurveyorsInspection?
    /// Whether the camera is turned away from the authored view (feature 544; presentation only).
    var orbited: Bool = false
    /// The hint level shown, 1 … 3; 0 while no hint is shown (feature 545; presentation only).
    var hintLevel: Int = 0
    /// The hint shown at ``hintLevel``, ``StarlightSurveyorsPresenter/searchingText`` while its search runs, or
    /// ``StarlightSurveyorsPresenter/noHintText`` when the play has no hint; nil while no hint is shown (feature 545).
    var hintText: String?
    /// The failure explanation (`StarlightSurveyorsFailureExplanation(play:)`: what went wrong, then the advice), nil
    /// without a failure (feature 545).
    var explanation: String?
    /// The mode (feature 545).
    var mode: StarlightSurveyorsMode = .campaign
    /// The highest open level (feature 545).
    var frontier: Int = 1
    /// The level's difficulty band, 1 … 5 (the five bands of 20; feature 545).
    var band: Int = 1
    /// The best stars of the current level, 0 … 3 (0 while it has not been won; feature 545).
    var bestStars: Int = 0
    /// The stars of each won level, by level number (the level picker; feature 545).
    var stars: [Int: Int] = [:]
    /// The goal in words: "Win in at most k turns and zooms for 3 stars" (feature 545).
    var goalLabel: String = ""
    /// The level the picker holds, 1 … ``frontier`` (presentation only; feature 545).
    var pickedLevel: Int = 1

    /// "Band b of 5" (feature 545).
    var bandLabel: String { "Band \(band) of 5" }

    /// "Best: s of 3 stars", or "Best: not won yet" while the level has not been won (feature 545).
    var starsLabel: String {
        bestStars > 0 ? "Best: \(bestStars) of 3 stars" : "Best: not won yet"
    }

    /// "Mode: campaign", "Mode: practice" or "Mode: daily" (feature 545).
    var modeLabel: String { "Mode: " + Self.modeName(mode) }

    /// The mode's name: campaign, practice or daily (feature 545).
    nonisolated static func modeName(_ mode: StarlightSurveyorsMode) -> String {
        switch mode {
        case .campaign: return "campaign"
        case .practice: return "practice"
        case .daily: return "daily"
        }
    }

    /// The picker's line for level `level`: "Level n, band b", with ", s of 3 stars" once it has been won
    /// (feature 545).
    func levelLabel(_ level: Int) -> String {
        let band: Int = StarlightSurveyorsProgress.band(of: level)
        if let won = stars[level] { return "Level \(level), band \(band), \(won) of 3 stars" }
        return "Level \(level), band \(band)"
    }

    /// Moves the picked level `step` levels, clamped to 1 … ``frontier`` (the "Level -" and "Level +" buttons;
    /// presentation only; feature 545).
    func movePicked(_ step: Int) { pickedLevel = min(max(pickedLevel + step, 1), max(frontier, 1)) }

    /// The goal with a certified length of `certified` turns and zooms (feature 545): "Win in at most k turns and
    /// zooms for 3 stars".
    nonisolated static func goalText(certified: Int) -> String {
        "Win in at most \(certified) turns and zooms for 3 stars"
    }

    /// The inspected target in words at the followed play's pose and locks
    /// (`StarlightSurveyorsInspection.words(in:)`), or nil without an inspection or a play (feature 544). It names a
    /// target, so its words follow later actions.
    var inspectedLabel: String? {
        guard let target = inspected, let play else { return nil }
        let snapshot: StarlightSurveyorsSceneSnapshot = StarlightSurveyorsSceneSnapshot(play: play, crystalFraction: 0,
                                                                                        levelNumber: levelNumber,
                                                                                        time: 0)
        return target.words(in: snapshot)
    }

    /// The preview, the grabbed ring, the inspection and the orbit flag back to their defaults (a new play; feature
    /// 544).
    func clearPresentation() {
        preview = nil
        previewLabel = nil
        grabbed = nil
        inspected = nil
        orbited = false
    }

    /// A preview in words (feature 544, research R15): "Preview: " and the kernel's progress description after the
    /// accepted steps (the gimbals' angles, the zoom, the checkpoints locked, the actions left), then, for a lock, the
    /// locked checkpoint's pairs, otherwise the next checkpoint's pairs at the previewed pose (the kernel's pair
    /// descriptions), and, when a step was refused, "refused: " with the refusal in words and its reason code.
    static func previewText(_ preview: StarlightSurveyorsPreview, level: StarlightSurveyorsLevel) -> String {
        var parts: [String] = [level.progressDescription(pose: preview.pose, report: preview.report,
                                                         actionsLeft: preview.actionsLeft)]
        var pairs: [StarlightSurveyorsPairReport] = []
        let locking: Bool = preview.acceptedActions.last == .lock
        if locking {
            let locked: Int = preview.locks.count - 1
            for checkpoint in preview.report.checkpoints where checkpoint.checkpoint == locked {
                pairs = checkpoint.pairs
            }
        } else if let next = preview.report.preview {
            pairs = next.pairs
        }
        for pair in pairs { parts.append(level.pairDescription(pair)) }
        if let refusal = preview.refusal, !preview.actions.isEmpty {
            let index: Int = min(max(preview.accepted, 0), preview.actions.count - 1)
            let words: String = StarlightSurveyorsGestureController.refusalReason(refusal,
                                                                                   action: preview.actions[index])
            parts.append("refused: " + words)
        }
        return "Preview: " + parts.joined(separator: "; ")
    }

    /// A refused action's code without the engine's `action.rule.` prefix (the refusal log keeps bare codes).
    static func bareCode(_ code: String) -> String {
        code.hasPrefix(rulePrefix) ? String(code.dropFirst(rulePrefix.count)) : code
    }

    /// The bare reason code at the end of a gesture's explanation of a refusal (the controller's
    /// `refusalReason(_:action:)` ends with " (" + code + ")"), or nil for any other explanation (a stage, a drag off
    /// the rings, the zoom already set; feature 544).
    static func explainedRefusalCode(_ reason: String) -> String? {
        guard reason.hasSuffix(")"), let open = reason.range(of: " (", options: .backwards) else { return nil }
        let code: String = String(reason[open.upperBound..<reason.index(before: reason.endIndex)])
        guard code.hasPrefix("r02-g25.") else { return nil }
        return code
    }

    /// The panel's words for a refused action (`refusalText(code:control:)` inside "That change was refused: ….");
    /// `control`, when given, tells a refused `level.next` from a refused `level.select` (feature 545).
    static func refusalMessage(code: String, control: String? = nil) -> String {
        "That change was refused: \(refusalText(code: code, control: control))."
    }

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

    /// The reason code of a level not yet open, or of `level.next` with no next open level (feature 545; the
    /// adapter's `r02-g25.locked`).
    static let lockedCode: String = StarlightSurveyorsExperienceRule.locked

    /// The reason code of an impossible daily date (feature 545; the adapter's `r02-g25.date`).
    static let dateCode: String = StarlightSurveyorsExperienceRule.date

    /// The words of a refused `level.select` (feature 545).
    static let lockedText: String = "that level is not open yet: win the level before it"

    /// The words of a refused `level.next` (feature 545).
    static let noNextText: String = "there is no next open level"

    /// The words of an impossible daily date (feature 545).
    static let dateText: String = "that date does not exist"

    /// A refused action's reason code in words: the rule's code (`r02-g25....`), with or without the engine's
    /// `action.rule.` prefix (an action result's code carries it). Since feature 545 `r02-g25.locked` reads
    /// ``noNextText`` when `control` is `level.next`, else ``lockedText``; `r02-g25.date` reads ``dateText``.
    static func refusalText(code: String, control: String? = nil) -> String {
        let rule: String = code.hasPrefix(rulePrefix) ? String(code.dropFirst(rulePrefix.count)) : code
        switch rule {
        case "r02-g25.stage": return "the level is over: undo a failed commit or go to the next level"
        case "r02-g25.action": return "that cannot be done here (a fixed gimbal, gimbal y at its limit, no wider or "
            + "narrower zoom, every checkpoint already locked, none locked), or there is nothing to undo or redo"
        case "r02-g25.budget": return "no actions are left: unlock, undo a turn or zoom, or commit"
        case "r02-g25.stale": return "the play changed before the action arrived"
        case "r02-g25.level": return "the next level could not be made"
        case "r02-g25.generation": return "the next level could not be made"
        // Feature 545: a level not yet open (or no next open level) and an impossible daily date.
        case lockedCode: return control == "level.next" ? noNextText : lockedText
        case dateCode: return dateText
        case StarlightSurveyorsExperienceRule.notWhole:
            return "the gimbal, the step, the level number and the date must be whole numbers"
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

/// One entry of the refusal log (feature 544): the bare reason code of a refused send or of a gesture released on a
/// refusal and the level it happened on. At most 64, oldest dropped; never leaves the device.
struct StarlightSurveyorsRefusalEntry: Equatable {
    /// The bare reason code (`r02-g25.action`, `r02-g25.budget`, `r02-g25.stage`, …).
    let code: String
    /// The level number (1 … 100) the refusal happened on.
    let levelNumber: Int

    /// The entry in words: "r02-g25.budget on level 12".
    var words: String { code + " on level \(levelNumber)" }
}

/// The presenter of Starlight Surveyors.
@MainActor
final class StarlightSurveyorsPresenter: ExperiencePresenter {
    /// The pure core this presenter draws.
    typealias Core = StarlightSurveyorsExperienceCore

    /// The most entries kept in ``refusalLog`` (feature 544).
    static let refusalLogLimit: Int = 64

    /// The single tutorial sentence of feature 543, no longer shown: since feature 545 the panel shows the tutorial
    /// step's instruction (`core.tutorial.text`). Kept as a name.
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
    /// The last snapshot drawn (tests, the description and the gestures), with the presentation state applied through
    /// the adapter (feature 544): the preview, the grabbed ring, the inspection and the orbit.
    private(set) var lastSnapshot: StarlightSurveyorsSceneSnapshot?
    /// The presenter's copy of the core, kept while the level and the play stay the same, that carries the crystal
    /// state (the won commit's presentation time) across frames (see the file header).
    private var crystalCore: StarlightSurveyorsExperienceCore?
    /// The gesture controller (feature 544): ring drags, pinches, dial and pip taps and presses, inspecting taps,
    /// double taps and orbits.
    private(set) var gestures: StarlightSurveyorsGestureController = StarlightSurveyorsGestureController()
    /// The camera's orbit, clamped (feature 544; presentation only; passed with every pointer event).
    private(set) var orbit: StarlightSurveyorsViewOrbit = .authored
    /// The refused sends and gestures released on a refusal with their bare code and level number, oldest first, at
    /// most ``refusalLogLimit`` (feature 544; on the device only).
    private(set) var refusalLog: [StarlightSurveyorsRefusalEntry] = []
    /// The host's core last drawn or described (without presentation state; feature 544).
    private var lastCore: StarlightSurveyorsExperienceCore?
    /// The presentation time of the last frame drawn, seconds (feature 544: a refreshed snapshot keeps it).
    private var lastTime: Double = 0
    /// The level number of the play last followed (feature 544: a new one is a new play).
    private var followedLevel: Int?
    /// The latest core seen (feature 545): hints, the daily date and the progress lines read it.
    private(set) var latestCore: StarlightSurveyorsExperienceCore?
    /// The play the shown hint belongs to; nil while no hint is shown (feature 545).
    private var hintPlay: StarlightSurveyorsPlay?
    /// The hint texts of levels 1 … 3 searched for a play (nil texts: the play has no hint), one search per play
    /// (feature 545).
    private var hintCache: (play: StarlightSurveyorsPlay, texts: [String]?)?
    /// The search under way, off the main actor, for ``hintPlay`` (feature 545); tests may await its end.
    private(set) var hintSearch: Task<Void, Never>?
    /// The hint generation (feature 545): raised by every new search and every hidden hint; a search whose generation
    /// is no longer current owns nothing.
    private(set) var hintGeneration: Int = 0
    /// What the hint line shows while the search runs (feature 545).
    static let searchingText: String = "Finding a hint…"
    /// What the hint line shows when the play has no hint (won, or not under way; feature 545).
    static let noHintText: String = "No hint now: the level is not being played."

    /// What a presented core depends on (feature 544): the host's core (its `==` compares the level and the play) and
    /// the presentation state.
    private struct PresentationKey: Equatable {
        /// The host's core.
        let core: StarlightSurveyorsExperienceCore
        /// The previewed single steps.
        let preview: [StarlightSurveyorsAction]?
        /// The grabbed ring.
        let grabbed: StarlightSurveyorsAxis?
        /// The inspected target.
        let inspected: StarlightSurveyorsInspection?
        /// The orbit.
        let orbit: StarlightSurveyorsViewOrbit
    }

    /// The last presented core with its key (feature 544): the preview's kernel apply runs once per change, not per
    /// frame.
    private var presentedCache: (key: PresentationKey, core: StarlightSurveyorsExperienceCore)?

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

    /// Follows `core`'s play in the mirror when it changed. A new play (an opening, `level.next`, reset or restore:
    /// another level number, or records that do not extend the followed ones) returns the preview, the grabbed ring,
    /// the inspection and the orbit to their defaults (feature 544), as the adapter's own reset does.
    private func follow(_ core: StarlightSurveyorsExperienceCore) {
        lastCore = core
        let previous: StarlightSurveyorsPlay? = mirror.play
        let changed: Bool = previous != core.play || mirror.levelNumber != core.levelNumber
            || followedLevel != core.levelNumber
        guard changed else { return }
        let fresh: Bool = Self.isNewPlay(previous, core.play, followedLevel: followedLevel,
                                         levelNumber: core.levelNumber)
        followedLevel = core.levelNumber
        mirror.levelNumber = core.levelNumber
        mirror.follow(core.play)
        if fresh { resetPresentation() }
    }

    /// Whether `next` (of level `levelNumber`) is a new play after `previous` (of level `followedLevel`): no play was
    /// followed, the level number changed, or `next`'s records do not extend `previous`'s (a reset or a restore; the
    /// records are append-only, undo and redo included).
    static func isNewPlay(_ previous: StarlightSurveyorsPlay?, _ next: StarlightSurveyorsPlay, followedLevel: Int?,
                          levelNumber: Int) -> Bool {
        guard let previous, followedLevel == levelNumber else { return true }
        let old: [StarlightSurveyorsRecord] = previous.records
        let new: [StarlightSurveyorsRecord] = next.records
        guard new.count >= old.count else { return true }
        return !new.starts(with: old)
    }

    /// Returns the preview, the grabbed ring, the inspection and the orbit to their defaults and cancels a gesture in
    /// progress (feature 544: a new play). Nothing is sent.
    func resetPresentation() {
        mirror.clearPresentation()
        if gestures.state != .idle { gestures.cancel() }
        orbit = .authored
        refresh()
    }

    /// `core` with the presentation state applied through the adapter (feature 544): `setPreview` (the kernel's own
    /// preview of the steps) or `clearPreview`, `grab`, `inspect` (none for a target the level lacks) and `setOrbit`
    /// (clamped) or `resetView`. A copy: the host's core, its digest and its save do not change. Cached while nothing
    /// it reads changes.
    private func presented(_ core: StarlightSurveyorsExperienceCore) -> StarlightSurveyorsExperienceCore {
        let key: PresentationKey = PresentationKey(core: core, preview: mirror.preview, grabbed: mirror.grabbed,
                                                   inspected: mirror.inspected, orbit: orbit)
        if let cached = presentedCache, cached.key == key { return cached.core }
        var copy: StarlightSurveyorsExperienceCore = core
        if let actions = mirror.preview {
            copy.setPreview(actions)
        } else {
            copy.clearPreview()
        }
        copy.grab(mirror.grabbed)
        copy.inspect(mirror.inspected)
        if orbit.isAuthored {
            copy.resetView()
        } else {
            copy.setOrbit(orbit)
        }
        presentedCache = (key: key, core: copy)
        return copy
    }

    /// `snapshot` (of the crystal copy, the same level and play) with the presentation state of `shown` (feature 544).
    private static func decorated(_ snapshot: StarlightSurveyorsSceneSnapshot,
                                  _ shown: StarlightSurveyorsExperienceCore) -> StarlightSurveyorsSceneSnapshot {
        snapshot.previewing(shown.previewed).grabbing(shown.grabbed).inspecting(shown.inspected)
            .orbiting(shown.orbit)
    }

    /// Takes what the adapter made of the presentation state into the presenter and the mirror (feature 544): the
    /// inspection (none for a target the level lacks), the orbit (clamped) and the preview in words.
    private func absorb(_ shown: StarlightSurveyorsExperienceCore) {
        if mirror.inspected != shown.inspected { mirror.inspected = shown.inspected }
        if orbit != shown.orbit { orbit = shown.orbit }
        let orbited: Bool = !orbit.isAuthored
        if mirror.orbited != orbited { mirror.orbited = orbited }
        var label: String?
        if let preview = shown.previewed {
            label = StarlightSurveyorsMirror.previewText(preview, level: shown.play.level)
        }
        if mirror.previewLabel != label { mirror.previewLabel = label }
    }

    /// Re-applies the presentation state to the last core seen, so tests, the description and the next gesture read
    /// it (feature 544). The last snapshot is replaced only once a frame was drawn (the probes and the gestures wait
    /// for the first frame); it keeps the last frame's time and the crystal copy's crystal fraction.
    private func refresh() {
        guard let base = lastCore else { return }
        let shown: StarlightSurveyorsExperienceCore = presented(base)
        absorb(shown)
        guard lastSnapshot != nil else { return }
        let crystal: StarlightSurveyorsExperienceCore = crystalCopy(of: base)
        lastSnapshot = Self.decorated(crystal.snapshot(time: lastTime, reduceMotion: reduceMotion), shown)
    }

    /// The presenter's crystal copy of `core`: the kept copy while it equals `core` (the same level number and
    /// play), else `core` itself (which then becomes the kept copy).
    private func crystalCopy(of core: StarlightSurveyorsExperienceCore) -> StarlightSurveyorsExperienceCore {
        if let kept = crystalCore, kept == core { return kept }
        return core
    }

    /// Draws `core` at host tier `tier`, logging tier changes; notes the frame on the crystal copy (see the header).
    /// The drawn snapshot carries the presentation state (feature 544): the preview, the grabbed ring, the inspection
    /// and the orbit.
    func draw(_ core: StarlightSurveyorsExperienceCore, tier: Int, context: RenderContext, frame: FrameInfo) throws {
        let drawn: StarlightSurveyorsTier = StarlightSurveyorsTier.of(tier)
        if tierLog.last?.tier != drawn.index {
            let reason: String = tierLog.isEmpty ? "first frame" : "quality controller changed the tier"
            tierLog.append(StarlightSurveyorsTierChange(tier: drawn.index, reason: reason))
        }
        follow(core)
        if latestCore != core { absorbProgress(core) }
        let time: Double = frame.time.isFinite ? max(0, frame.time) : 0
        lastTime = time
        let shown: StarlightSurveyorsExperienceCore = presented(core)
        absorb(shown)
        var crystal: StarlightSurveyorsExperienceCore = crystalCopy(of: core)
        let snapshot: StarlightSurveyorsSceneSnapshot =
            Self.decorated(crystal.snapshot(time: time, reduceMotion: reduceMotion), shown)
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

    /// The state in words; also refreshes the mirror. Since feature 544 it ends with the preview in words, the
    /// inspected target's words ("Inspected " and the kernel's description) and the last explanation or refusal.
    /// Since feature 545 a failure is told by its explanation (what went wrong, then the advice), and the mode, band,
    /// goal and best stars sentences (then the tutorial instruction and the hint when shown) follow the status.
    func describe(_ core: StarlightSurveyorsExperienceCore) -> String {
        let play: StarlightSurveyorsPlay = core.play
        let level: StarlightSurveyorsLevel = play.level
        follow(core)
        refresh()
        absorbProgress(core)
        mirror.levelNumber = core.levelNumber
        mirror.actionsLeft = play.actionsLeft
        mirror.budget = level.budget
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
            // Since feature 545 the explanation (the same words, then the advice) in place of the short words.
            text += mirror.explanation ?? reason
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
        if !text.hasSuffix(" ") { text += " " }
        text += teachingText()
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

    /// The control panel: every kernel control sends through ``send(_:_:port:)`` (refusals shown and logged; feature
    /// 544); the Inspect buttons, "Inspect: none" and "Reset view" reach the presenter (presentation only); "Hint",
    /// "Dismiss tutorial", the modes and "Play level" reach it too (feature 545).
    func makeControls(_ port: ExperienceActionPort) -> AnyView {
        AnyView(StarlightSurveyorsControls(port: port, mirror: mirror, presenter: self,
                                           sendAction: { [weak self] (control: String, values: [Double]) in
                                               self?.send(control, values, port: port)
                                           },
                                           inspect: { [weak self] (target: StarlightSurveyorsInspection?) in
                                               self?.inspect(target)
                                           },
                                           resetView: { [weak self] in
                                               self?.resetView()
                                           }))
    }

    // MARK: Gestures and presentation (feature 544)

    /// The gesture controller's state (diagnostics, FR-R02G2504-013).
    var gestureState: StarlightSurveyorsGestureController.State { gestures.state }

    /// The grabbed ring's axis while a turn is held (diagnostics).
    var grabbedRing: StarlightSurveyorsAxis? { gestures.grabbed }

    /// The unwrapped swept angle in radians of the turn held, counter-clockwise positive (diagnostics).
    var sweptAngle: Double { gestures.sweptAngle }

    /// The net steps of the turn or pinch held (diagnostics).
    var gestureSteps: Int { gestures.steps }

    /// The previewed single steps, if any (diagnostics).
    var previewChange: [StarlightSurveyorsAction]? { mirror.preview }

    /// The preview drawn, with the kernel's judgement, if any (diagnostics).
    var preview: StarlightSurveyorsPreview? { lastSnapshot?.preview }

    /// The inspected target, if any (diagnostics).
    var inspected: StarlightSurveyorsInspection? { mirror.inspected }

    /// The canvas gestures turn gimbals, step the zoom and lock or unlock checkpoints; the preview, the grabbed ring,
    /// the inspection and the orbit are presentation state.
    var gestureActions: Set<String> { ["gimbal.turn", "zoom.step", "checkpoint.lock", "checkpoint.unlock"] }

    /// The native controls send every declared control.
    var nativeActions: Set<String> { Set(Core.actionIDs) }

    /// Routes a canvas touch through the gesture controller with the drawn snapshot, the view size in points and the
    /// orbit, and applies what it returns, in order: a kernel action through ``send(_:_:port:)`` (one each; the
    /// preview is dropped; once the engine refuses one, the remaining sends of the event and the controller's refusal
    /// words are dropped), a preview (judged by the adapter and drawn), a grabbed ring, an inspection, an orbit, a
    /// reset view and an explanation to the mirror's message (a refusal's code also to the refusal log). A finished,
    /// orbiting or cancelled gesture leaves no preview and no grabbed ring. Nothing happens before the first frame is
    /// drawn.
    func pointer(_ event: PointerEvent, viewSize: Vec2, port: ExperienceActionPort) {
        guard let drawn = lastSnapshot else { return }
        let actions: [StarlightSurveyorsGestureAction] = gestures.handle(event, viewSize: viewSize, snapshot: drawn,
                                                                         orbit: orbit)
        var refused: Bool = false
        for action in actions {
            if refused {
                if case .send = action { continue }
                if case .explain(let reason) = action, StarlightSurveyorsMirror.explainedRefusalCode(reason) != nil {
                    continue
                }
            }
            if case let .send(control, values) = action {
                mirror.preview = nil
                let result: ActionResult = send(control, values, port: port)
                if !result.isAccepted { refused = true }
                continue
            }
            apply(action)
        }
        let state: StarlightSurveyorsGestureController.State = gestures.state
        if state == .idle || state == .orbiting || state == .cancelled { mirror.preview = nil }
        if state == .idle || state == .cancelled || state == .twoFingers || state == .pinching
            || state == .orbiting {
            mirror.grabbed = nil
        }
        refresh()
    }

    /// Applies one presentation gesture action or explanation (see ``pointer(_:viewSize:port:)``).
    private func apply(_ action: StarlightSurveyorsGestureAction) {
        switch action {
        case .send:
            break
        case let .preview(actions):
            mirror.preview = actions
        case .clearPreview:
            mirror.preview = nil
        case let .grab(axis):
            mirror.grabbed = axis
        case let .inspect(target):
            mirror.inspected = target
        case let .orbit(turned):
            orbit = turned.clamped()
        case .resetView:
            orbit = .authored
        case let .explain(reason):
            mirror.message = reason
            if let code = StarlightSurveyorsMirror.explainedRefusalCode(reason) { log(code) }
        }
    }

    /// Cancels the touches in progress (suspension): nothing is sent; the preview and the grabbed ring disappear.
    func cancelPointers() {
        gestures.cancel()
        mirror.preview = nil
        mirror.grabbed = nil
        refresh()
    }

    /// Inspects `target`, or clears the inspection with nil ("Inspect: none") or a target the level lacks
    /// (presentation only; nothing is sent).
    func inspect(_ target: StarlightSurveyorsInspection?) {
        mirror.inspected = target
        refresh()
    }

    /// Returns the camera to the authored view ("Reset view"; presentation only).
    func resetView() {
        orbit = .authored
        refresh()
    }

    /// The panel's "Inspect: next star" target: the star after the inspected one (wrapping), or star 0 without a star
    /// inspected; nil for a level without stars.
    static func nextStar(after inspected: StarlightSurveyorsInspection?, count: Int) -> StarlightSurveyorsInspection? {
        guard count > 0 else { return nil }
        if case .star(let index)? = inspected { return .star((index + 1) % count) }
        return .star(0)
    }

    /// The panel's "Inspect: next lens" target: the lens after the inspected one (wrapping), or lens 0 without a lens
    /// inspected; nil for a level without lenses.
    static func nextLens(after inspected: StarlightSurveyorsInspection?, count: Int) -> StarlightSurveyorsInspection? {
        guard count > 0 else { return nil }
        if case .lens(let index)? = inspected { return .lens((index + 1) % count) }
        return .lens(0)
    }

    /// The panel's "Inspect: checkpoint" target: the checkpoint after the inspected one (wrapping), or without a
    /// checkpoint inspected the next one to lock (`locked`, the last one when every checkpoint is locked); nil for a
    /// level without checkpoints.
    static func nextCheckpoint(after inspected: StarlightSurveyorsInspection?, count: Int,
                               locked: Int) -> StarlightSurveyorsInspection? {
        guard count > 0 else { return nil }
        if case .checkpoint(let index)? = inspected { return .checkpoint((index + 1) % count) }
        return .checkpoint(min(max(locked, 0), count - 1))
    }

    /// Keeps the bare `code` with the current level number in ``refusalLog`` (at most ``refusalLogLimit`` entries,
    /// oldest dropped).
    private func log(_ code: String) {
        let level: Int = lastCore?.levelNumber ?? mirror.levelNumber
        refusalLog.append(StarlightSurveyorsRefusalEntry(code: StarlightSurveyorsMirror.bareCode(code),
                                                         levelNumber: level))
        if refusalLog.count > Self.refusalLogLimit {
            refusalLog.removeFirst(refusalLog.count - Self.refusalLogLimit)
        }
    }

    /// Sends `control` with `values`, shows a refusal in words in the panel and logs its bare code with the level
    /// number; an accepted action leaves no message (feature 544).
    @discardableResult
    func send(_ control: String, _ values: [Double], port: ExperienceActionPort) -> ActionResult {
        // Cleared first, so the description the shell takes after an accepted action carries no stale message.
        mirror.message = nil
        let result: ActionResult = port.send(control, values)
        if !result.isAccepted {
            mirror.message = StarlightSurveyorsMirror.refusalMessage(code: result.code, control: control)
            log(result.code)
        }
        refresh()
        return result
    }

    // MARK: Teaching and progression (feature 545, R02-G25-05)

    /// The teaching and progress sentences of the description (feature 545): the mode, the band, the goal, the best
    /// stars, then the tutorial instruction and the hint when shown; each ends in a full stop, joined by spaces.
    private func teachingText() -> String {
        var parts: [String] = [mirror.modeLabel, mirror.bandLabel, mirror.goalLabel, mirror.starsLabel]
        if let tutorial = mirror.tutorialText { parts.append("Tutorial: " + tutorial) }
        if let hint = mirror.hintText {
            parts.append((mirror.hintLevel > 0 ? "Hint \(mirror.hintLevel) of 3: " : "Hint: ") + hint)
        }
        var sentences: [String] = []
        for part in parts {
            sentences.append(part.hasSuffix(".") || part.hasSuffix("…") ? part : part + ".")
        }
        return sentences.joined(separator: " ")
    }

    /// Takes the core's teaching and progress state into the mirror (feature 545): the tutorial instruction, the
    /// failure explanation, the mode, the open levels with their stars, the band, the goal and the best stars. A change
    /// of the play (or of the level or the mode: a fresh opening) hides the hint, so the next press shows level 1.
    private func absorbProgress(_ core: StarlightSurveyorsExperienceCore) {
        let previous: StarlightSurveyorsExperienceCore? = latestCore
        if previous?.levelNumber != core.levelNumber { mirror.pickedLevel = core.levelNumber }
        var reopened: Bool = false
        if let previous, previous.levelNumber != core.levelNumber || previous.mode != core.mode { reopened = true }
        latestCore = core
        if let shown = hintPlay, shown != core.play || reopened { clearHint() }
        let tutorial: String? = core.tutorial == .done ? nil : core.tutorial.text
        if mirror.tutorialText != tutorial { mirror.tutorialText = tutorial }
        let explanation: String? = core.failureExplanation?.text
        if mirror.explanation != explanation { mirror.explanation = explanation }
        if mirror.mode != core.mode { mirror.mode = core.mode }
        let frontier: Int = core.progress.frontier
        if mirror.frontier != frontier { mirror.frontier = frontier }
        let picked: Int = min(max(mirror.pickedLevel, 1), max(frontier, 1))
        if mirror.pickedLevel != picked { mirror.pickedLevel = picked }
        var stars: [Int: Int] = [:]
        for (number, result) in core.progress.solved { stars[number] = result.stars }
        if mirror.stars != stars { mirror.stars = stars }
        let band: Int = core.band
        if mirror.band != band { mirror.band = band }
        let best: Int = core.progress.stars(of: core.levelNumber)
        if mirror.bestStars != best { mirror.bestStars = best }
        let goal: String = StarlightSurveyorsMirror.goalText(certified: core.certifiedActionCount)
        if mirror.goalLabel != goal { mirror.goalLabel = goal }
    }

    /// Hides the hint shown and drops a search under way; the generation is raised so that search owns nothing.
    private func clearHint() {
        hintSearch?.cancel()
        hintSearch = nil
        hintGeneration += 1
        hintPlay = nil
        mirror.hintLevel = 0
        mirror.hintText = nil
    }

    /// The hint texts of levels 1 … 3 of `play` from one plan (`StarlightSurveyorsHints.hint(level:play:certified:)`
    /// at level 1 against the certified plan's puzzle moves `certified`): a turn, zoom or lock hint gives each level's
    /// text by `StarlightSurveyorsHint.moveText(level:move:position:on:)` from the play's position — the texts
    /// `hint(level:play:certified:)` gives at each level, as the suggested action is the same at every level; a commit,
    /// stuck or retry hint reads the same at every level; nil when the play has no hint (won, or not under way). Runs
    /// off the main actor (one search of at most `StarlightSurveyorsHints.workBound` states).
    nonisolated static func hintTexts(_ play: StarlightSurveyorsPlay,
                                      certified: [StarlightSurveyorsMove]) -> [String]? {
        guard let first = StarlightSurveyorsHints.hint(level: 1, play: play, certified: certified) else { return nil }
        var move: StarlightSurveyorsMove?
        switch first.action {
        case .turn(let axis, let step)?: move = .turn(axis, step)
        case .zoom(let step)?: move = .zoom(step)
        case .lock?: move = .lock
        default: move = nil
        }
        let position: StarlightSurveyorsPuzzle.Position =
            StarlightSurveyorsPuzzle.Position(pose: play.pose, locks: play.locks, actionsSpent: play.actionsSpent)
        var texts: [String] = []
        for level in 1...3 {
            var text: String?
            if let move {
                text = StarlightSurveyorsHint.moveText(level: level, move: move, position: position, on: play.level)
            }
            texts.append(text ?? first.text)
        }
        return texts
    }

    /// Shows the next hint level (1 → 2 → 3, then 3 again) for the current play ("Hint"); never sends an action. The
    /// search runs once per play in a detached task, never on the main actor or the frame: meanwhile the hint line
    /// reads ``searchingText`` (a press during the search raises the level it will show); the result is shown only
    /// when its generation is still current and its play is the presenter's, and later levels come from the cache.
    func showHint() {
        guard let core = latestCore else { return }
        let play: StarlightSurveyorsPlay = core.play
        let certified: [StarlightSurveyorsMove] = core.certifiedMoves
        let next: Int = hintPlay == play ? min(mirror.hintLevel + 1, 3) : 1
        if let cached = hintCache, cached.play == play {
            reveal(cached.texts, level: next, play: play)
            return
        }
        if hintSearch != nil, hintPlay == play {
            mirror.hintLevel = next   // the search for this play is running; it shows this level
            return
        }
        hintSearch?.cancel()
        hintGeneration += 1
        let generation: Int = hintGeneration
        hintPlay = play
        mirror.hintLevel = next
        mirror.hintText = Self.searchingText
        hintSearch = Task.detached(priority: .userInitiated) { [weak self] in
            let texts: [String]? = StarlightSurveyorsPresenter.hintTexts(play, certified: certified)
            await self?.finishSearch(texts, play: play, generation: generation)
        }
    }

    /// Takes the hint texts searched for `play` by the search of `generation`: cached and shown when that generation is
    /// still current and `play` is the presenter's (a stale search changes nothing, not even the handle of a newer
    /// search).
    private func finishSearch(_ texts: [String]?, play: StarlightSurveyorsPlay, generation: Int) {
        guard generation == hintGeneration, hintPlay == play, latestCore?.play == play else { return }
        hintSearch = nil
        hintCache = (play: play, texts: texts)
        reveal(texts, level: mirror.hintLevel, play: play)
    }

    /// Shows level `level` of `texts` for `play`, or ``noHintText`` (level 0) when the play has no hint.
    private func reveal(_ texts: [String]?, level: Int, play: StarlightSurveyorsPlay) {
        hintPlay = play
        guard let texts, texts.indices.contains(level - 1) else {
            mirror.hintLevel = 0
            mirror.hintText = Self.noHintText
            return
        }
        mirror.hintLevel = level
        mirror.hintText = texts[level - 1]
    }

    /// Ends the tutorial of the current level (`tutorial.dismiss`).
    @discardableResult
    func dismissTutorial(port: ExperienceActionPort) -> ActionResult {
        send("tutorial.dismiss", [], port: port)
    }

    /// Plays open level `level` in campaign mode (`level.select [level]`; a level not yet open is refused in words).
    @discardableResult
    func selectLevel(_ level: Int, port: ExperienceActionPort) -> ActionResult {
        send("level.select", [Double(level)], port: port)
    }

    /// Plays the daily level of `date` (`mode.daily [year, month, day]`; the local calendar date by default, which
    /// never leaves the device; the core never reads a clock).
    @discardableResult
    func playDaily(port: ExperienceActionPort,
                   date: DateComponents = StarlightSurveyorsPresenter.today()) -> ActionResult {
        send("mode.daily", Self.dateValues(date), port: port)
    }

    /// Replays the current level with the practice budget (`mode.practice`).
    @discardableResult
    func playPractice(port: ExperienceActionPort) -> ActionResult {
        send("mode.practice", [], port: port)
    }

    /// Returns to the campaign (`mode.campaign`).
    @discardableResult
    func playCampaign(port: ExperienceActionPort) -> ActionResult {
        send("mode.campaign", [], port: port)
    }

    /// The local calendar date now: Gregorian year, month and day in the current time zone.
    static func today() -> DateComponents {
        Calendar(identifier: .gregorian).dateComponents(in: .current, from: Date())
    }

    /// The values of `mode.daily` for `date`: year, month, day (0 for a missing part, which the core refuses).
    static func dateValues(_ date: DateComponents) -> [Double] {
        [Double(date.year ?? 0), Double(date.month ?? 0), Double(date.day ?? 0)]
    }
}
#endif
