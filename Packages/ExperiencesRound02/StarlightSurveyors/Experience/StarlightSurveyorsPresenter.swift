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
//
// Feature 546 (R02-G25-06) T-R02G2506-005 (FR-R02G2506-001 … 009; clarifications Q1 … Q5; research R1 … R12): the
// presenter routes `StarlightSurveyorsFeedbackPlan.after(old:new:)` (an announcement and a haptic) through its feedback
// route (`feedback`, injectable; the shared `ExperienceFeedback` by default) once for every new core it takes in, from
// the frame or the description, and keeps a feedback log (`feedbackLog`, `StarlightSurveyorsFeedbackEntry`, at most
// 256) beside the tier log and the refusal log (whose entries, the bare code and the level number, are unchanged). An
// injectable feedback clock (`feedbackClock`, `CACurrentMediaTime` by default) applies
// `StarlightSurveyorsFeedbackPlan.speaks(_:at:lastOutcomeAt:)`: a `state` or `rejection` routed within 0.5 s of the
// last `outcome` is logged and felt but not spoken, so an outcome is never talked over. A send the engine refuses (a
// button, an adjustable element or one step of a gesture) is announced and felt (`refused(code:)`) and the panel shows
// exactly the plan's sentence (`refusalText(code:)`, e.g. "That date does not exist.") in place of the former "That
// change was refused: …" line: `StarlightSurveyorsMirror.refusalText(code:control:)` and
// `refusalMessage(code:control:)` forward to it (the control no longer changes the words) and the mirror's former
// `lockedText`, `noNextText` and `dateText` are removed. A gesture's own explanation (a drag from empty space or
// outside playing, a tap on the current zoom segment, zero net steps, a step the controller refuses itself) stays shown
// in words and logged as feature 544 built it, never announced or felt; a preview's refusal words are unchanged. A
// revealed hint is announced as `state` (`hint(text:)`). Previews, the grabbed ring, inspections, the view orbit and
// its reset, the tutorial's dismissal and the Sound choice are not announced. The scene's lights
// (`StarlightSurveyorsLights`: the glow, the won blaze and each glow shell) step toward the drawn snapshot every drawn
// frame by the frame clock's elapsed time (0.15 s fades, 0.45 s under Reduce Flashing); the first frame, and a frame
// whose clock did not move forward (an off-screen still at the same or an earlier time than the last frame), settle
// them. `reduceMotion || reduceFlashing` is passed to `snapshot(time:reduceMotion:)`, so a won commit's
// crystallization shows at once under either. The ambient loop (`StarlightSurveyorsSound`) is offered the recipe of the
// play (`StarlightSurveyorsSoundRecipe.recipe(play:)`) when the first core is taken in, when a level or mode opens and
// when that recipe changes; an accepted turn, zoom, lock, unlock, undo or redo that leaves the play playing plays the
// play's audition (`StarlightSurveyorsAudition.of(play:)`) when the sound is on, on screen and active, never a preview,
// a refusal or the commit. The adjustable gimbals and zoom of the panel send one `gimbal.turn [axis, ±1]` or
// `zoom.step [±1]` each through ``StarlightSurveyorsPresenter/send(_:_:port:)`` (`adjustGimbal(_:step:port:)`,
// `adjustZoom(step:port:)`), planned like any other send. A tier change or a memory warning resets no eased level,
// feedback log or sound state. The mirror carries the summary element's text
// (`StarlightSurveyorsFeedbackPlan.summaryText(core:)`), the adjustable controls' values, every control's value in
// words (clarification Q2) and the sound choice (off by default; saved since R02-G25-07). Presentation only. Modelled
// on `CrystalQuarryPresenter` (feature 536, T-R02G2406-005).
//
// Feature 547 (R02-G25-07) T-R02G2507-006 (FR-R02G2507-004, 007, 008, 009; clarifications Q1, Q3, Q4; research R13,
// R14): the mirror carries whether the current level has a verified result to replay (`replayAvailable`: the core's
// `canReplay(level:)` for its level, outside replay), whether a replay runs (`replaying`: the core's mode is
// `replay(level:)`) and its position (`replayPosition`, the trace actions applied, and `replayLength`, the trace's
// actions: the core's own counts), read as "Step p of n"; the mode's name is
// `StarlightSurveyorsFeedbackPlan.modeName(_:)` (campaign, practice, daily or replay), so the panel and the
// announcements use the same word.
// `startReplay(port:)`, `stepReplay(port:)` and `stopReplay(port:)` send `replay.start [level]`, `replay.step` and
// `replay.stop` through ``send(_:_:port:)``, so a refusal (`r02-g25.no-replay`, `r02-g25.replay-end` or
// `r02-g25.replay`) is shown and announced in the plan's words ("There is no saved solution to replay for this
// level.", "The replay is over.", "Stop the replay first.") and its bare code kept in `refusalLog` like every other
// refusal. A replay step adds one record to the same play, so the crystal copy, the feedback and the audition treat it
// like the action it applies: the commit step's crystallization starts at `noteShown(time:)` as after any won commit
// (0.5 s after the first frame drawn, at once under Reduce Motion or Reduce Flashing, `crystalAtOnce`). During replay
// "Hint" shows the no-hint line (the core's `hint(level:)` is nil in replay). The Sound button saves the choice through
// `settings.sound [1/0]` (`saveSound(on:port:)`, through ``send(_:_:port:)``), and the saved choice (`core.soundOn`)
// is applied when the experience opens or is restored (the first core taken in) and whenever it changes, replacing
// R02-G25-06's presenter-held choice (`setSound(on:)` stays as a presentation-only path that saves nothing). The
// results a restore dropped (`core.reconciliationDropped`) are announced once per presenter (a restore opens the
// experience with a fresh presenter) as `state` through the feedback route, in the words of
// ``StarlightSurveyorsPresenter/droppedText(_:)`` ("n saved results could not be checked and were removed.", "1 saved
// result could not be checked and was removed."). Modelled on `CrystalQuarryPresenter` (feature 537,
// T-R02G2407-006).
#if os(iOS)
import Foundation
import QuartzCore
import StarlightSurveyorsCore
import SwiftUI
import VisualCoreAudioDSP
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

    /// "Mode: campaign", "Mode: practice", "Mode: daily" or "Mode: replay" (feature 545; replay since feature 547).
    var modeLabel: String { "Mode: " + Self.modeName(mode) }

    /// The mode's name: campaign, practice or daily (feature 545), or replay (feature 547); since feature 547
    /// T-R02G2507-006 the feedback plan's `StarlightSurveyorsFeedbackPlan.modeName(_:)`, so the panel and the
    /// announcements use the same word.
    nonisolated static func modeName(_ mode: StarlightSurveyorsMode) -> String {
        StarlightSurveyorsFeedbackPlan.modeName(mode)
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

    /// The panel's sentence for a refused action of reason code `code`: since feature 546 exactly the feedback plan's
    /// sentence (`StarlightSurveyorsFeedbackPlan.refusalText(code:)`, clarification Q1), the words that are announced.
    /// `control` (feature 545) no longer changes the words: a refused `level.next` and a refused `level.select` both
    /// read "That level is not open yet, or there is no next open level.".
    static func refusalMessage(code: String, control: String? = nil) -> String {
        StarlightSurveyorsFeedbackPlan.refusalText(code: code)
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

    /// A refused action's reason code in words, read with or without the engine's ``rulePrefix``. Since feature 546 it
    /// forwards to `StarlightSurveyorsFeedbackPlan.refusalText(code:)` (clarification Q1's sentences, e.g. "That date
    /// does not exist."); `control` (feature 545) no longer changes the words.
    static func refusalText(code: String, control: String? = nil) -> String {
        StarlightSurveyorsFeedbackPlan.refusalText(code: code)
    }

    // MARK: Accessibility (feature 546, R02-G25-06)

    /// The latest core taken in, for the summary element and the Next level value (feature 546); nil before the first.
    var summaryCore: StarlightSurveyorsExperienceCore?
    /// Whether the sound is on (feature 546; off by default; since feature 547 the core's saved choice, `soundOn`).
    var soundOn: Bool = false
    /// Whether the current level has a verified result with a trace to replay, outside replay (feature 547).
    var replayAvailable: Bool = false
    /// Whether a replay is running: the core's mode is `replay(level:)` (feature 547).
    var replaying: Bool = false
    /// The trace actions of the running replay applied so far (the core's `replayPosition`; 0 when no replay runs;
    /// feature 547).
    var replayPosition: Int = 0
    /// The actions of the running replay's trace, the commit included (the core's `replayLength`; 0 when no replay
    /// runs; feature 547).
    var replayLength: Int = 0

    /// The replay position line and its value (feature 547): "Step p of n".
    var replayPositionLabel: String { "Step \(replayPosition) of \(replayLength)" }

    /// Step's value (feature 547): "step p of n", the trace actions applied of the trace's.
    var replayStepValue: String { "step \(replayPosition) of \(replayLength)" }

    /// Stop's value (feature 547): the trace's actions, "n steps" ("1 step" for one).
    var replayStopValue: String { replayLength == 1 ? "1 step" : "\(replayLength) steps" }

    /// Replay's value (feature 547): "level n", the level whose verified result it replays.
    var replayValue: String { "level \(levelNumber)" }

    /// The summary element's text (feature 546, clarification Q2): `StarlightSurveyorsFeedbackPlan.summaryText(core:)`
    /// of the latest core; empty before the first.
    var summary: String {
        guard let core = summaryCore else { return "" }
        return StarlightSurveyorsFeedbackPlan.summaryText(core: core)
    }

    /// The value of gimbal `axis` (0 x, 1 y, 2 z): its adjustable element's and its Turn buttons' (clarification Q2),
    /// the angle in degrees with a true minus sign ("−15°", `StarlightSurveyorsFeedbackPlan.gimbalValue(_:play:)`);
    /// "no pose" while no play is followed.
    func gimbalValue(_ axis: Int) -> String {
        guard let play, let gimbal = StarlightSurveyorsAxis(rawValue: axis) else { return "no pose" }
        return StarlightSurveyorsFeedbackPlan.gimbalValue(gimbal, play: play)
    }

    /// The zoom's value, also the Zoom buttons' (clarification Q2): "2.5×, setting 3 of 4"
    /// (`StarlightSurveyorsFeedbackPlan.zoomValue(_:)`); "no pose" while no play is followed.
    var zoomValue: String {
        guard let play else { return "no pose" }
        return StarlightSurveyorsFeedbackPlan.zoomValue(play)
    }

    /// Lock's value (clarification Q2): "c of K checkpoints locked, checkpoint k would pass" (or "would not pass"), or
    /// "every checkpoint locked"; "no checkpoint" while no play is followed.
    var lockValue: String {
        guard let play else { return "no checkpoint" }
        return StarlightSurveyorsFeedbackPlan.lockValue(play)
    }

    /// Unlock's value (clarification Q2): "c of K checkpoints locked"; "no checkpoint" while no play is followed.
    var unlockValue: String {
        guard let play else { return "no checkpoint" }
        return StarlightSurveyorsFeedbackPlan.unlockValue(play)
    }

    /// Commit's value (clarification Q2): "would win", or "would fail: " and the level's failure words of the report.
    var commitValue: String {
        guard let play else { return "would fail: no play" }
        return StarlightSurveyorsFeedbackPlan.commitValue(play)
    }

    /// Undo's value (clarification Q2): "available" or "not available" (`StarlightSurveyorsPlay.canUndo`).
    var undoValue: String { StarlightSurveyorsFeedbackPlan.availability(play?.canUndo == true) }

    /// Redo's value (clarification Q2): "available" or "not available" (`StarlightSurveyorsPlay.canRedo`).
    var redoValue: String { StarlightSurveyorsFeedbackPlan.availability(play?.canRedo == true) }

    /// Next level's value (feature 546): "level n" when a next open level exists, else "no further level open".
    var nextLevelValue: String {
        guard let next = summaryCore?.progress.nextOpen(after: levelNumber) else { return "no further level open" }
        return "level \(next)"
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
    /// The feedback route of announcements and haptics (feature 546; tests inject their own).
    var feedback: ExperienceFeedback = .shared
    /// The feedback clock in seconds (feature 546; `CACurrentMediaTime` by default, tests inject their own): the time
    /// of every routed plan, for `StarlightSurveyorsFeedbackPlan.speaks(_:at:lastOutcomeAt:)`.
    var feedbackClock: () -> Double = { CACurrentMediaTime() }
    /// Every routed feedback plan, oldest first, at most ``feedbackLogLimit`` (feature 546; tests and diagnostics:
    /// each entry holds the announcement's kind and text, the haptic and the trigger), with VoiceOver on or off.
    private(set) var feedbackLog: [StarlightSurveyorsFeedbackEntry] = []
    /// The most feedback entries kept (feature 546).
    static let feedbackLogLimit: Int = 256
    /// The feedback-clock time the last `outcome` was routed; nil before one (feature 546).
    private(set) var lastOutcomeAt: Double?
    /// How many routed plans were logged and felt but not spoken because an outcome was held (feature 546; tests).
    private(set) var heldAnnouncements: Int = 0
    /// The eased light levels drawn by the scene (feature 546).
    private(set) var lights: StarlightSurveyorsLights
    /// The frame time of the last draw, for easing the lights; nil before the first frame (which settles them).
    private var lastFrameTime: Double?
    /// The ambient loop and the play's audition (feature 546). Tests may replace it, before the sound is turned on,
    /// with a policy over recording players (`StarlightSurveyorsSound(recipe:makePlayer:makeVoice:)`).
    var sound: StarlightSurveyorsSound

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
        lights = StarlightSurveyorsLights(reducedFlash: reduceFlashing)
        // A placeholder recipe until the first core is taken in, which offers its own (feature 546).
        sound = StarlightSurveyorsSound(recipe: AmbientLoopRecipe.gentle)
        scene.reducedMotion = reduceMotion
        scene.reducedFlash = reduceFlashing
    }

    /// Whether a won commit's crystallization shows at once (feature 546, clarification Q3): Reduce Motion or Reduce
    /// Flashing; the value passed to `snapshot(time:reduceMotion:)`.
    var crystalAtOnce: Bool { reduceMotion || reduceFlashing }

    /// The `u_won` value of the last frame drawn by the shader path (feature 546; tests): the scene's.
    var lastWonLight: Double { scene.lastWonLight }

    /// The tests' seam: before `setup`, replaces the instrument program's fragment source with one that does not
    /// compile.
    func breakInstrumentShader() {
        scene.instrumentFragment = "this is not a shader;"
    }

    /// Why the scene draws its fallback; nil while the programs work.
    var fallbackReason: String? { scene.fallbackReason }

    /// The presentation time of the frame that first showed the current won commit (the start of the crystal); nil
    /// while playing, after a failed commit, before that frame, or under Reduce Motion or (feature 546) Reduce
    /// Flashing before a won commit was drawn.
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
        lastSnapshot = Self.decorated(crystal.snapshot(time: lastTime, reduceMotion: crystalAtOnce), shown)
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
        if latestCore != core {
            absorbFeedback(core)
            absorbProgress(core)
        }
        if mirror.summaryCore != core { mirror.summaryCore = core }
        let time: Double = frame.time.isFinite ? max(0, frame.time) : 0
        lastTime = time
        let shown: StarlightSurveyorsExperienceCore = presented(core)
        absorb(shown)
        var crystal: StarlightSurveyorsExperienceCore = crystalCopy(of: core)
        let snapshot: StarlightSurveyorsSceneSnapshot =
            Self.decorated(crystal.snapshot(time: time, reduceMotion: crystalAtOnce), shown)
        crystal.noteShown(time: time)
        crystalCore = crystal
        lastSnapshot = snapshot
        // The lights settle on the very first frame; every later change, a level change included, fades, stepped by
        // the frame clock from the drawn snapshot (feature 546). A frame whose clock did not move forward (an
        // off-screen still drawn at the same or an earlier time than the last frame, never a live frame) is not a
        // frame sequence and settles them too, so a still shows the state at rest. A tier change or a memory warning
        // resets nothing.
        if let last = lastFrameTime, frame.time.isFinite, frame.time > last {
            lights.step(toward: snapshot, elapsed: frame.time - last)
        } else {
            lights.settle(to: snapshot)
        }
        if frame.time.isFinite { lastFrameTime = frame.time }
        scene.lights = lights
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
        absorbFeedback(core)
        absorbProgress(core)
        if mirror.summaryCore != core { mirror.summaryCore = core }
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

    /// The native controls send every declared control (since feature 547 the panel's Replay, Step, Stop replay and
    /// Sound send `replay.start`, `replay.step`, `replay.stop` and `settings.sound`).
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

    /// Sends `control` with `values`, shows a refusal in words in the panel (since feature 546 the feedback plan's
    /// sentence), announces and feels it (`StarlightSurveyorsFeedbackPlan.refused(code:)`) and logs its bare code with
    /// the level number; an accepted action leaves no message (feature 544).
    @discardableResult
    func send(_ control: String, _ values: [Double], port: ExperienceActionPort) -> ActionResult {
        // Cleared first, so the description the shell takes after an accepted action carries no stale message.
        mirror.message = nil
        let result: ActionResult = port.send(control, values)
        if !result.isAccepted {
            mirror.message = StarlightSurveyorsMirror.refusalMessage(code: result.code, control: control)
            route(StarlightSurveyorsFeedbackPlan.refused(code: result.code))   // feature 546: announced and felt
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
        absorbSaved(core, previous: previous)    // feature 547: the first core and a change of the choice are seen
        absorbReplay(core)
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
    /// During replay (feature 547) no search runs and the line reads ``noHintText``, as the core's `hint(level:)` is
    /// nil in replay.
    func showHint() {
        guard let core = latestCore else { return }
        let play: StarlightSurveyorsPlay = core.play
        if case .replay = core.mode {
            reveal(nil, level: 1, play: play)
            return
        }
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

    /// Shows level `level` of `texts` for `play`, or ``noHintText`` (level 0) when the play has no hint. Since feature
    /// 546 a newly shown hint (or the no-hint line) is announced as `state` (`hint(text:)`); the searching line is not.
    private func reveal(_ texts: [String]?, level: Int, play: StarlightSurveyorsPlay) {
        hintPlay = play
        let beforeLevel: Int = mirror.hintLevel
        let beforeText: String? = mirror.hintText
        if let texts, texts.indices.contains(level - 1) {
            mirror.hintLevel = level
            mirror.hintText = texts[level - 1]
        } else {
            mirror.hintLevel = 0
            mirror.hintText = Self.noHintText
        }
        if let text = mirror.hintText, beforeLevel != mirror.hintLevel || beforeText != text {
            route(StarlightSurveyorsFeedbackPlan.hint(text: text))
        }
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

    // MARK: Feedback, sound and adjustable controls (feature 546, R02-G25-06)

    /// Plays `plan` through the feedback route and logs it (at most ``feedbackLogLimit``);
    /// ``StarlightSurveyorsFeedbackPlan/none`` does nothing. The haptic is always played; the announcement is posted
    /// when `StarlightSurveyorsFeedbackPlan.speaks(_:at:lastOutcomeAt:)` allows it at the feedback clock's time (a
    /// `state` or `rejection` within 0.5 s of the last `outcome` is held: logged and felt, not spoken); an `outcome`
    /// records its time.
    func route(_ plan: StarlightSurveyorsFeedbackPlan) {
        guard plan != StarlightSurveyorsFeedbackPlan.none else { return }
        let now: Double = feedbackClock()
        if let haptic = plan.haptic { feedback.haptic(haptic) }
        if let text = plan.text, let kind = plan.kind {
            if StarlightSurveyorsFeedbackPlan.speaks(kind, at: now, lastOutcomeAt: lastOutcomeAt) {
                feedback.announce(text, kind: kind)
            } else {
                heldAnnouncements += 1
            }
            if kind == .outcome { lastOutcomeAt = now }
        }
        feedbackLog.append(StarlightSurveyorsFeedbackEntry(plan))
        if feedbackLog.count > Self.feedbackLogLimit {
            feedbackLog.removeFirst(feedbackLog.count - Self.feedbackLogLimit)
        }
    }

    /// Takes a new core into the feedback and the sound, once per core (from the frame or the description): routes the
    /// plan of the change from the latest core, plays the play's audition after accepted player records of the same
    /// play that leave it playing (a turn, zoom, lock, unlock, undo or redo; never the commit, which ends the play),
    /// and offers the ambient recipe when a level or mode opened or the recipe changed. The first core only offers its
    /// recipe, so the sound never holds the placeholder. Runs before ``absorbProgress(_:)``, which takes the core as
    /// the latest.
    private func absorbFeedback(_ core: StarlightSurveyorsExperienceCore) {
        guard let previous = latestCore else {
            sound.offer(Self.recipe(core))
            return
        }
        guard previous != core else { return }
        let plan: StarlightSurveyorsFeedbackPlan = StarlightSurveyorsFeedbackPlan.after(old: previous, new: core)
        route(plan)
        let opened: Bool = previous.levelNumber != core.levelNumber || previous.mode != core.mode
            || plan.trigger == StarlightSurveyorsFeedbackPlan.levelTrigger
        if !opened, mirror.soundOn, core.play.stage == .playing,
           Self.addsPlayerRecord(from: previous.play, to: core.play) {
            sound.audition(StarlightSurveyorsAudition.of(play: core.play))
        }
        if opened || Self.recipe(previous) != Self.recipe(core) { sound.offer(Self.recipe(core)) }
    }

    /// Whether `new` is `old` (the same level) plus records of which at least one is a player record (a turn, zoom,
    /// lock, unlock, commit, undo or redo; `StarlightSurveyorsFeedbackPlan.control(of:)` names it).
    static func addsPlayerRecord(from old: StarlightSurveyorsPlay, to new: StarlightSurveyorsPlay) -> Bool {
        let oldRecords: [StarlightSurveyorsRecord] = old.records
        let newRecords: [StarlightSurveyorsRecord] = new.records
        guard old.level == new.level, newRecords.count > oldRecords.count,
              newRecords.starts(with: oldRecords) else { return false }
        for record in newRecords.dropFirst(oldRecords.count)
        where StarlightSurveyorsFeedbackPlan.control(of: record.kind) != nil {
            return true
        }
        return false
    }

    /// The ambient recipe of `core`: its checkpoints locked, the next checkpoint's stars inside their lenses, its
    /// actions left and its stage (`StarlightSurveyorsSoundRecipe.recipe(play:)`).
    static func recipe(_ core: StarlightSurveyorsExperienceCore) -> AmbientLoopRecipe {
        StarlightSurveyorsSoundRecipe.recipe(play: core.play)
    }

    /// Turns the sound on or off (presentation only, saves nothing; never announced); turning it on plays the recipe
    /// of the current play. Since feature 547 the Sound button saves the choice through ``saveSound(on:port:)`` and the
    /// saved choice is applied by ``absorbSaved(_:previous:)``.
    func setSound(on: Bool) {
        if on, let core = latestCore { sound.offer(Self.recipe(core)) }
        sound.setWanted(on)
        mirror.soundOn = on
    }

    /// The controls view appeared (the loop may play).
    func controlsAppeared() { sound.setOnScreen(true) }

    /// The controls view disappeared (the loop and any audition stop).
    func controlsDisappeared() { sound.setOnScreen(false) }

    /// The scene became active or inactive.
    func sceneActive(_ active: Bool) { sound.setActive(active) }

    /// The summary element's words (feature 546): the mirror's summary of the latest core.
    var summaryText: String { mirror.summary }

    /// The adjustable element of gimbal `axis` was incremented (`step` +1) or decremented (−1): sends one
    /// `gimbal.turn [axis, step]` through ``send(_:_:port:)`` (clarification Q2), so a refusal (gimbal y at ±85°, no
    /// action left, a fixed gimbal) is shown, logged, announced and felt, and an accepted turn is planned like any
    /// other.
    @discardableResult
    func adjustGimbal(_ axis: StarlightSurveyorsAxis, step: Int, port: ExperienceActionPort) -> ActionResult {
        send("gimbal.turn", [Double(axis.rawValue), Double(step)], port: port)
    }

    /// The zoom's adjustable element was incremented (`step` +1: `zoom.step [1]`, zoom in) or decremented (−1: zoom
    /// out): one send through ``send(_:_:port:)`` (clarification Q2); an end of the zoom list is refused and announced.
    @discardableResult
    func adjustZoom(step: Int, port: ExperienceActionPort) -> ActionResult {
        send("zoom.step", [Double(step)], port: port)
    }

    // MARK: Persistence and replay (feature 547, R02-G25-07)

    /// The trigger of the dropped-results announcement in the feedback log (feature 547).
    static let droppedTrigger: String = "dropped"

    /// Whether the dropped-results announcement was made (once per presenter; feature 547).
    private(set) var droppedAnnounced: Bool = false

    /// Saves the sound choice through `settings.sound [1]` or `[0]` (feature 547) with ``send(_:_:port:)``, so a
    /// refusal is worded and logged; the change taken in turns the loop on or off (``absorbSaved(_:previous:)``
    /// applies `core.soundOn`). Never announced.
    @discardableResult
    func saveSound(on: Bool, port: ExperienceActionPort) -> ActionResult {
        send("settings.sound", [on ? 1 : 0], port: port)
    }

    /// Starts the replay of the current level's verified result (`replay.start [level]`; refused in words without
    /// one; during a replay it restarts it; feature 547).
    @discardableResult
    func startReplay(port: ExperienceActionPort) -> ActionResult {
        let level: Int = latestCore?.levelNumber ?? mirror.levelNumber
        return send("replay.start", [Double(level)], port: port)
    }

    /// Applies the next action of the running replay (`replay.step`; refused in words after the last, once the play
    /// has left `playing` or outside replay; feature 547).
    @discardableResult
    func stepReplay(port: ExperienceActionPort) -> ActionResult {
        send("replay.step", [], port: port)
    }

    /// Stops the running replay and returns to the campaign at that level, or the frontier when it is not open
    /// (`replay.stop`; refused in words outside replay; feature 547).
    @discardableResult
    func stopReplay(port: ExperienceActionPort) -> ActionResult {
        send("replay.stop", [], port: port)
    }

    /// The words for `count` saved results a restore could not check and removed (feature 547): "n saved results
    /// could not be checked and were removed.", "1 saved result could not be checked and was removed."; empty for 0 or
    /// fewer.
    static func droppedText(_ count: Int) -> String {
        if count <= 0 { return "" }
        if count == 1 { return "1 saved result could not be checked and was removed." }
        return "\(count) saved results could not be checked and were removed."
    }

    /// The plan of `count` dropped results (feature 547): kind `state` with ``droppedText(_:)``, no haptic, trigger
    /// ``droppedTrigger``; `StarlightSurveyorsFeedbackPlan.none` for 0 or fewer.
    static func droppedPlan(_ count: Int) -> StarlightSurveyorsFeedbackPlan {
        guard count > 0 else { return StarlightSurveyorsFeedbackPlan.none }
        return StarlightSurveyorsFeedbackPlan(text: droppedText(count), kind: .state, haptic: nil,
                                              trigger: droppedTrigger)
    }

    /// Takes the saved parts of `core` in (feature 547): the saved sound choice when the first core arrives (the
    /// experience opens or is restored: `previous` is nil) or the choice changes, and the dropped results announced
    /// once through the feedback route (``droppedPlan(_:)``). `previous` is the core taken in before `core`.
    private func absorbSaved(_ core: StarlightSurveyorsExperienceCore, previous: StarlightSurveyorsExperienceCore?) {
        if previous == nil || previous?.soundOn != core.soundOn {
            // As `setSound(on:)`, with the recipe of this core (`latestCore` is still the previous one).
            if core.soundOn { sound.offer(Self.recipe(core)) }
            sound.setWanted(core.soundOn)
            if mirror.soundOn != core.soundOn { mirror.soundOn = core.soundOn }
        }
        if !droppedAnnounced, core.reconciliationDropped > 0 {
            droppedAnnounced = true
            route(Self.droppedPlan(core.reconciliationDropped))
        }
    }

    /// Takes the replay state of `core` into the mirror (feature 547): Replay is offered for a level with a verified
    /// result that has a trace, outside replay; during replay the position is the core's trace actions applied of the
    /// trace's actions.
    private func absorbReplay(_ core: StarlightSurveyorsExperienceCore) {
        var replaying: Bool = false
        if case .replay = core.mode { replaying = true }
        if mirror.replaying != replaying { mirror.replaying = replaying }
        let available: Bool = !replaying && core.canReplay(level: core.levelNumber)
        if mirror.replayAvailable != available { mirror.replayAvailable = available }
        if mirror.replayPosition != core.replayPosition { mirror.replayPosition = core.replayPosition }
        if mirror.replayLength != core.replayLength { mirror.replayLength = core.replayLength }
    }
}
#endif
