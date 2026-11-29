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
// Feature 535 (R02-G24-05) T-R02G2405-005 (FR-R02G2405-001 … 006, 008, 009, 010; clarifications Q1 … Q5) adds teaching
// and progression to the panel: the tutorial instruction (`core.tutorial.text` until the step is `done`, replacing the
// presenter's single tutorial sentence, which is kept only as a name), the hint at its current level (`showHint()`,
// "Hint": each press raises the level 1 → 2 → 3; any change of the play — an accepted action, a select or rotate
// included, undo, redo, an opening, a level or a mode — hides it, so the next press shows level 1; one search per play
// through `CrystalQuarryHints.hint(level:play:certified:)` with the core's certified plan, run off the main actor in a
// detached task, with a generation counter so that a stale search never owns the hint state; hints never send an
// action), the failure explanation (`CrystalQuarryFailureExplanation(play:)`, shown in the panel in place of the
// mirror's short `failureText`, which stays the status line), the mode, the open levels, the level's band ("Band b of
// 5"), its goal ("Win in at most k actions for 3 stars", "1 action" in the singular, k the certified plan's length) and
// its best stars ("Best: s of 3 stars" or "Best: not won yet", `core.progress.stars(of:)`). The description includes
// them. The daily level is asked for with today's local calendar date read here (`playDaily(port:date:)`, `mode.daily
// [year, month, day]`); the core never reads a clock. A refused `level.select` or `level.next` (`r02-g24.locked`: "that
// level is not open yet") and an impossible date (`r02-g24.date`: "that date cannot be used") read in words and are
// logged by code like every refusal. The gesture wiring of feature 534 is unchanged. Modelled on
// `ErosionPainterPresenter` (feature 525, T-R02G2305-005).
// Feature 536 (R02-G24-06) T-R02G2406-005 (FR-R02G2406-001 … 009; clarifications Q1 … Q5): the presenter routes
// `CrystalQuarryFeedbackPlan.after(old:new:)` (an announcement and a haptic) through its feedback route (`feedback`,
// injectable; the shared `ExperienceFeedback` by default) once for every new core it takes in, from the frame or the
// description, and keeps a feedback log (`feedbackLog`, `CrystalQuarryFeedbackEntry`, at most 256) beside the tier log
// and the refusal log (whose entries, the bare code and the level number, are unchanged). An injectable feedback clock
// (`feedbackClock`, `CACurrentMediaTime` by default) applies `CrystalQuarryFeedbackPlan.speaks(_:at:lastOutcomeAt:)`:
// a `state` or `rejection` routed within 0.5 s of the last `outcome` is logged and felt but not spoken, so an outcome
// is never talked over. Refusals are announced and felt (`refused(code:)`) and the panel shows exactly the plan's
// sentence (`refusalText(code:)`, e.g. "That date cannot be used.") in place of the former "That change was refused: …"
// line; `CrystalQuarryMirror.refusalText(code:)` forwards to it, and a preview's refusal keeps feature 534's lower-case
// words inside "Preview refused (…): …" (a preview is never sent nor announced). A revealed hint is announced as
// `state` (`hint(text:)`). The cursor, previews, inspections, the view, the tutorial's dismissal and the Sound toggle
// are not announced (the controls speak their own values); a plane selection or rotation alone plans nothing. The
// scene's lights (`CrystalQuarryLights`: the glow, the won blaze and each glow shell) step toward the drawn snapshot
// every drawn frame by the frame clock's elapsed time (0.15 s fades, 0.45 s under Reduce Flashing); the first frame,
// and a frame whose clock did not move forward (an off-screen still at the same or an earlier time than the last
// frame), settle them. `reduceMotion || reduceFlashing` is passed to `snapshot(time:reduceMotion:)`, so a commit's lift
// shows at once under either. The ambient loop (`CrystalQuarrySound`) is offered the recipe of the target gems
// exposed, the energy left, the actions left and the stage when the first core is taken in, when a level or mode opens
// and when that recipe changes; a move of the panel's cursor (`moveCursor(columns:rows:)`), an accepted change and a
// plane selection or rotation play the cursor cell's audition (`CrystalQuarryAudition.of(column:canAct:)`) when the
// sound is on, on screen and active; previews play none. A tier change or a memory warning resets no eased level,
// feedback log or sound state. The mirror carries the summary element's text
// (`CrystalQuarryFeedbackPlan.summaryText(core:cursor:)`), the adjustable controls' values and every control's value in
// words (clarification Q2) and the sound choice (off by default; saving it is R02-G24-07). Presentation only. Modelled
// on `ErosionPainterPresenter` (feature 526, T-R02G2306-005).
// Feature 537 (R02-G24-07) T-R02G2407-006 (FR-R02G2407-004, 007, 008, 009; clarifications Q1, Q3, Q4): the mirror
// carries whether the current level has a verified result to replay (`replayAvailable`: the core's
// `canReplay(level:)` for its level, outside replay), whether a replay runs (`replaying`: the core's mode is
// `replay(level:)`) and its position (`replayPosition`, the trace actions applied, and `replayLength`, the trace's
// actions: the core's own counts), read as "Step p of n"; the mode's name is `CrystalQuarryFeedbackPlan.modeName(_:)`
// (campaign, practice, daily or replay), so the panel and the announcements use the same word. `startReplay(port:)`,
// `stepReplay(port:)` and `stopReplay(port:)` send `replay.start [level]`, `replay.step` and `replay.stop` through
// ``send(_:_:port:)``, so a refusal (`r02-g24.no-replay`, `r02-g24.replay-end` or `r02-g24.replay`) is shown and
// announced in the plan's words ("There is no saved solution to replay for this level.", "The replay is over.", "Stop
// the replay first.") and its bare code kept in `refusalLog` like every other refusal. A replay step adds one record
// to the same play, so the lift copy, the feedback and the audition treat it like the action it applies: the commit
// step's rise starts at `noteShown(time:)` as after any commit (0.5 s after the first frame drawn, at once under Reduce
// Motion or Reduce Flashing). During replay "Hint" shows the no-hint line (the core's `hint(level:)` is nil in replay).
// The Sound button saves the choice through `settings.sound [1/0]` (`saveSound(on:port:)`, through
// ``send(_:_:port:)``), and the saved choice (`core.soundOn`) is applied when the experience opens or is restored (the
// first core taken in) and whenever it changes, replacing R02-G24-06's presenter-held choice (`setSound(on:)` stays as
// a presentation-only path that saves nothing). The results a restore dropped (`core.reconciliationDropped`) are
// announced once per presenter (a restore opens the experience with a fresh presenter) as `state` through the feedback
// route, in the words of ``CrystalQuarryPresenter/droppedText(_:)`` ("n saved results could not be checked and were
// removed.", "1 saved result could not be checked and was removed."). Modelled on `ErosionPainterPresenter`
// (feature 527, T-R02G2307-006).
#if os(iOS)
import CrystalQuarryCore
import Foundation
import QuartzCore
import SwiftUI
import VisualCoreAudioDSP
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
    /// The tutorial instruction of the current step (`core.tutorial.text`, feature 535); nil once the step is `done`.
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
    /// The hint level shown, 1 … 3; 0 while no hint is shown (feature 535; presentation only).
    var hintLevel: Int = 0
    /// The hint shown at ``hintLevel``, ``CrystalQuarryPresenter/searchingText`` while its search runs, or
    /// ``CrystalQuarryPresenter/noHintText`` when the play has no hint; nil while no hint is shown (feature 535).
    var hintText: String?
    /// The failure explanation (`CrystalQuarryFailureExplanation(play:)`: what went wrong, then the advice), nil
    /// without a failure (feature 535).
    var explanation: String?
    /// The mode (feature 535).
    var mode: CrystalQuarryMode = .campaign
    /// The highest open level (feature 535).
    var frontier: Int = 1
    /// The level's difficulty band, 1 … 5 (the five bands of 20; feature 535).
    var band: Int = 1
    /// The best stars of the current level, 0 … 3 (0 while it has not been won; feature 535).
    var bestStars: Int = 0
    /// The stars of each won level, by level number (the level picker; feature 535).
    var stars: [Int: Int] = [:]
    /// The goal in words: "Win in at most k actions for 3 stars" (feature 535).
    var goalLabel: String = ""
    /// The level the picker holds, 1 … ``frontier`` (presentation only; feature 535).
    var pickedLevel: Int = 1

    /// "Band b of 5" (feature 535).
    var bandLabel: String { "Band \(band) of 5" }

    /// "Best: s of 3 stars", or "Best: not won yet" while the level has not been won (feature 535).
    var starsLabel: String {
        bestStars > 0 ? "Best: \(bestStars) of 3 stars" : "Best: not won yet"
    }

    /// "Mode: campaign", "Mode: practice", "Mode: daily" or "Mode: replay" (feature 535; replay since feature 537).
    var modeLabel: String { "Mode: " + Self.modeName(mode) }

    /// The mode's name: campaign, practice or daily (feature 535), or replay (feature 537); since feature 537
    /// T-R02G2407-006 the feedback plan's `CrystalQuarryFeedbackPlan.modeName(_:)`, so the panel and the announcements
    /// use the same word.
    nonisolated static func modeName(_ mode: CrystalQuarryMode) -> String {
        CrystalQuarryFeedbackPlan.modeName(mode)
    }

    /// The picker's line for level `level`: "Level n, band b", with ", s of 3 stars" once it has been won
    /// (feature 535).
    func levelLabel(_ level: Int) -> String {
        let band: Int = CrystalQuarryProgress.band(of: level)
        if let won = stars[level] { return "Level \(level), band \(band), \(won) of 3 stars" }
        return "Level \(level), band \(band)"
    }

    /// Moves the picked level `step` levels, clamped to 1 … ``frontier`` (the "Level -" and "Level +" buttons;
    /// presentation only; feature 535).
    func movePicked(_ step: Int) { pickedLevel = min(max(pickedLevel + step, 1), max(frontier, 1)) }

    /// The goal with `certified` planning actions in the certified plan (feature 535): "Win in at most k actions for 3
    /// stars" ("1 action" in the singular).
    nonisolated static func goalText(certified: Int) -> String {
        let unit: String = certified == 1 ? "action" : "actions"
        return "Win in at most \(certified) \(unit) for 3 stars"
    }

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
            return "Preview refused (" + code + "): " + previewReasonText(code: refusal.reasonCode)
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

    /// The panel's sentence for a refused action of reason code `code`: since feature 536 exactly the feedback plan's
    /// sentence (`CrystalQuarryFeedbackPlan.refusalText(code:)`, clarification Q1), the words that are announced.
    static func refusalMessage(code: String) -> String {
        CrystalQuarryFeedbackPlan.refusalText(code: code)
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

    /// The reason code of a level not yet open, or of `level.next` with no next open level (feature 535; the
    /// adapter's `r02-g24.locked`).
    static let lockedCode: String = "r02-g24.locked"

    /// The reason code of an impossible daily date (feature 535; the adapter's `r02-g24.date`).
    static let dateCode: String = "r02-g24.date"

    /// A refused action's reason code in words, read with or without the engine's ``rulePrefix``. Since feature 536 it
    /// forwards to `CrystalQuarryFeedbackPlan.refusalText(code:)` (clarification Q1's sentences, e.g. "That date
    /// cannot be used.").
    static func refusalText(code: String) -> String {
        CrystalQuarryFeedbackPlan.refusalText(code: code)
    }

    /// A refused preview's reason code in lower-case words, inside "Preview refused (…): …" (feature 534's words,
    /// unchanged by feature 536: a preview is not a sent action and is never announced), with or without the engine's
    /// ``rulePrefix``.
    static func previewReasonText(code: String) -> String {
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
        // Feature 535: a level not yet open (or no next open level) and an impossible daily date.
        case lockedCode: return "that level is not open yet"
        case dateCode: return "that date cannot be used"
        case CrystalQuarryExperienceRule.notWhole:
            return "the column, row, plane, level number and date must be whole numbers"
        case CrystalQuarryExperienceRule.plane: return "this level has no plane of that number"
        default: return "that action is not available now"
        }
    }

    // MARK: Accessibility (feature 536, R02-G24-06)

    /// The latest core taken in, for the summary element and the Next level value (feature 536); nil before the first.
    var summaryCore: CrystalQuarryExperienceCore?
    /// Whether the sound is on (feature 536; off by default; since feature 537 the core's saved choice, `soundOn`).
    var soundOn: Bool = false
    /// Whether the current level has a verified result with a trace to replay, outside replay (feature 537).
    var replayAvailable: Bool = false
    /// Whether a replay is running: the core's mode is `replay(level:)` (feature 537).
    var replaying: Bool = false
    /// The trace actions of the running replay applied so far (the core's `replayPosition`; 0 when no replay runs;
    /// feature 537).
    var replayPosition: Int = 0
    /// The actions of the running replay's trace, the commit included (the core's `replayLength`; 0 when no replay
    /// runs; feature 537).
    var replayLength: Int = 0

    /// The replay position line and its value (feature 537): "Step p of n".
    var replayPositionLabel: String { "Step \(replayPosition) of \(replayLength)" }

    /// Step's value (feature 537): "step p of n", the trace actions applied of the trace's.
    var replayStepValue: String { "step \(replayPosition) of \(replayLength)" }

    /// Stop's value (feature 537): the trace's actions, "n steps" ("1 step" for one).
    var replayStopValue: String { replayLength == 1 ? "1 step" : "\(replayLength) steps" }

    /// Replay's value (feature 537): "level n", the level whose verified result it replays.
    var replayValue: String { "level \(levelNumber)" }

    /// The summary element's text (feature 536, clarification Q2): `CrystalQuarryFeedbackPlan.summaryText(core:
    /// cursor:)` of the latest core and the panel's cursor cell; empty before the first core.
    var summary: String {
        guard let core = summaryCore else { return "" }
        return CrystalQuarryFeedbackPlan.summaryText(core: core, cursor: cursor)
    }

    /// The adjustable column's value (clarification Q2): "column c of W, " and the cursor cell in words (c counted
    /// from 1, W the lattice width).
    var columnValue: String { "column \(cursorColumn + 1) of \(latticeWidth), " + cellLabel }

    /// The adjustable row's value (clarification Q2): "row r of H, " and the cursor cell in words (r counted from 1,
    /// H the lattice height).
    var rowValue: String { "row \(cursorRow + 1) of \(latticeHeight), " + cellLabel }

    /// The adjustable plane's value, also the Plane and Rotate buttons' (clarification Q2): "plane i of P, <plane
    /// words>" (``planeLabel``, the same words as `CrystalQuarryFeedbackPlan.planeValue(_:)`).
    var planeValue: String { planeLabel }

    /// The piece holding the cursor cell after the planned splits (its first cell), nil off the lattice or while no
    /// play is followed (feature 536).
    var cursorPiece: CrystalQuarryCell? {
        guard let play, play.level.contains(cursor) else { return nil }
        let pieces: [[CrystalQuarryCell]] = CrystalQuarryRock.pieces(play.level, splits: play.plan.splits)
        guard pieces.indices.contains(cursor.row), pieces[cursor.row].indices.contains(cursor.column) else {
            return nil
        }
        return pieces[cursor.row][cursor.column]
    }

    /// Split's value (clarification Q2): "along <plane words> at <cell>", e.g. "along falling plane 3 at (2, 1)";
    /// "no plane" while no play is followed.
    var splitValue: String {
        guard let play else { return "no plane" }
        return "along " + play.selected.words + " at " + cursor.words
    }

    /// Unsplit's value (clarification Q2): the last split's words (the kernel's step description), or "nothing to take
    /// back".
    var unsplitValue: String {
        guard let play, let step = play.report.steps.last else { return "nothing to take back" }
        return play.level.stepDescription(step)
    }

    /// Lift's and Unlift's value (clarification Q2): the piece at the cursor and "lifted" or "not lifted" ("piece
    /// (2, 1), not lifted"), or "no piece".
    var liftValue: String {
        guard let play, let piece = cursorPiece else { return "no piece" }
        return "piece " + piece.words + (play.plan.lifts.contains(piece) ? ", lifted" : ", not lifted")
    }

    /// Commit's value (clarification Q2): "would win", or "would fail: " and the level's failure words of the current
    /// report.
    var commitValue: String {
        guard let play else { return "would fail: no play" }
        guard let failure = play.report.failure else { return "would win" }
        return "would fail: " + play.level.failureDescription(failure)
    }

    /// Undo's value (clarification Q2): "available" or "not available" (`CrystalQuarryPlay.canUndo`).
    var undoValue: String { play?.canUndo == true ? "available" : "not available" }

    /// Redo's value (clarification Q2): "available" or "not available" (`CrystalQuarryPlay.canRedo`).
    var redoValue: String { play?.canRedo == true ? "available" : "not available" }

    /// Next level's value (feature 536): "level n" when a next open level exists, else "no further level open".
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

    /// The single tutorial sentence of feature 533, no longer shown: since feature 535 the panel shows the tutorial
    /// step's instruction (`core.tutorial.text`). Kept as a name.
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
    /// The latest core seen (feature 535): hints, the daily date and the progress lines read it.
    private(set) var latestCore: CrystalQuarryExperienceCore?
    /// The play the shown hint belongs to; nil while no hint is shown (feature 535).
    private var hintPlay: CrystalQuarryPlay?
    /// The hint texts of levels 1 … 3 searched for a play (nil texts: the play has no hint), one search per play
    /// (feature 535).
    private var hintCache: (play: CrystalQuarryPlay, texts: [String]?)?
    /// The search under way, off the main actor, for ``hintPlay`` (feature 535); tests may await its end.
    private(set) var hintSearch: Task<Void, Never>?
    /// The hint generation (feature 535): raised by every new search and every hidden hint; a search whose generation
    /// is no longer current owns nothing.
    private(set) var hintGeneration: Int = 0
    /// What the hint line shows while the search runs (feature 535).
    static let searchingText: String = "Finding a hint…"
    /// What the hint line shows when the play has no hint (won, or not under way; feature 535).
    static let noHintText: String = "No hint now: the level is not being played."
    /// The feedback route of announcements and haptics (feature 536; tests inject their own).
    var feedback: ExperienceFeedback = .shared
    /// The feedback clock in seconds (feature 536; `CACurrentMediaTime` by default, tests inject their own): the time
    /// of every routed plan, for `CrystalQuarryFeedbackPlan.speaks(_:at:lastOutcomeAt:)`.
    var feedbackClock: () -> Double = { CACurrentMediaTime() }
    /// Every routed feedback plan, oldest first, at most ``feedbackLogLimit`` (feature 536; tests and diagnostics:
    /// each entry holds the announcement's kind and text, the haptic and the trigger), with VoiceOver on or off.
    private(set) var feedbackLog: [CrystalQuarryFeedbackEntry] = []
    /// The most feedback entries kept (feature 536).
    static let feedbackLogLimit: Int = 256
    /// The feedback-clock time the last `outcome` was routed; nil before one (feature 536).
    private(set) var lastOutcomeAt: Double?
    /// How many routed plans were logged and felt but not spoken because an outcome was held (feature 536; tests).
    private(set) var heldAnnouncements: Int = 0
    /// The eased light levels drawn by the scene (feature 536).
    private(set) var lights: CrystalQuarryLights
    /// The frame time of the last draw, for easing the lights; nil before the first frame (which settles them).
    private var lastFrameTime: Double?
    /// The ambient loop and the cursor cell's audition (feature 536).
    let sound: CrystalQuarrySound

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
        lights = CrystalQuarryLights(reducedFlash: reduceFlashing)
        // A placeholder recipe until the first core is taken in, which offers its own (feature 536).
        sound = CrystalQuarrySound(recipe: AmbientLoopRecipe.gentle)
        scene.reducedMotion = reduceMotion
        scene.reducedFlash = reduceFlashing
    }

    /// Whether the commit's lift shows at once (feature 536, clarification Q3): Reduce Motion or Reduce Flashing; the
    /// value passed to `snapshot(time:reduceMotion:)`.
    var liftAtOnce: Bool { reduceMotion || reduceFlashing }

    /// The `u_won` value of the last frame drawn by the shader path (feature 536; tests): the scene's.
    var lastWonLight: Double { scene.lastWonLight }

    /// The tests' seam: before `setup`, replaces the board program's fragment source with one that does not compile.
    func breakBoardShader() {
        scene.boardFragment = "this is not a shader;"
    }

    /// Why the scene draws its fallback; nil while the programs work.
    var fallbackReason: String? { scene.fallbackReason }

    /// The presentation time of the frame that first showed the current commit (the start of the rise); nil while
    /// playing, before that frame, with the lift settled, or under Reduce Motion or (feature 536) Reduce Flashing
    /// before a commit was drawn.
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
        lastSnapshot = Self.decorated(lift.snapshot(time: lastTime, reduceMotion: liftAtOnce), shown)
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
        if latestCore != core {
            absorbFeedback(core)
            absorbProgress(core)
        }
        if mirror.summaryCore != core { mirror.summaryCore = core }
        let time: Double = frame.time.isFinite ? max(0, frame.time) : 0
        lastTime = time
        let shown: CrystalQuarryExperienceCore = presented(core)
        absorb(shown)
        var lift: CrystalQuarryExperienceCore = liftCopy(of: core)
        let snapshot: CrystalQuarrySceneSnapshot =
            Self.decorated(lift.snapshot(time: time, reduceMotion: liftAtOnce), shown)
        lift.noteShown(time: time)
        liftCore = lift
        lastSnapshot = snapshot
        // The lights settle on the very first frame; every later change, a level change included, fades, stepped by
        // the frame clock from the drawn snapshot (feature 536). A frame whose clock did not move forward (an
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
    /// Since feature 535 a failure is told by its explanation (what went wrong, then the advice), and the mode, band,
    /// goal and best stars sentences (then the tutorial instruction and the hint when shown) follow the status.
    func describe(_ core: CrystalQuarryExperienceCore) -> String {
        let play: CrystalQuarryPlay = core.play
        let level: CrystalQuarryLevel = play.level
        follow(core)
        refresh()
        absorbFeedback(core)
        absorbProgress(core)
        if mirror.summaryCore != core { mirror.summaryCore = core }
        mirror.levelNumber = core.levelNumber
        mirror.actionsLeft = play.actionsLeft
        mirror.budget = level.budget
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
            // Since feature 535 the explanation (the same words, then the advice) in place of the short words.
            text += mirror.explanation ?? reason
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

    /// The control panel: every kernel control sends through ``send(_:_:port:)`` (refusals shown and logged); "Inspect
    /// at cursor", "Inspect: none" and "Reset view" reach the presenter (feature 534); "Hint", "Dismiss tutorial", the
    /// modes and "Play level" reach it too (feature 535).
    func makeControls(_ port: ExperienceActionPort) -> AnyView {
        AnyView(CrystalQuarryControls(port: port, mirror: mirror, presenter: self,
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

    /// The native controls send every declared control (since feature 537 the panel's Replay, Step, Stop replay and
    /// Sound send `replay.start`, `replay.step`, `replay.stop` and `settings.sound`).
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

    /// Sends `control` with `values`, shows a refusal in words in the panel (since feature 536 the feedback plan's
    /// sentence), announces and feels it (`CrystalQuarryFeedbackPlan.refused(code:)`) and logs its bare code with the
    /// level number; an accepted action leaves no message.
    @discardableResult
    func send(_ control: String, _ values: [Double], port: ExperienceActionPort) -> ActionResult {
        // Cleared first, so the description the shell takes after an accepted action carries no stale message.
        mirror.message = nil
        let result: ActionResult = port.send(control, values)
        if !result.isAccepted {
            mirror.message = CrystalQuarryMirror.refusalMessage(code: result.code)
            route(CrystalQuarryFeedbackPlan.refused(code: result.code))   // feature 536: announced and felt
            log(result.code)
        }
        refresh()
        return result
    }

    // MARK: Teaching and progression (feature 535, R02-G24-05)

    /// The teaching and progress sentences of the description (feature 535): the mode, the band, the goal, the best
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

    /// Takes the core's teaching and progress state into the mirror (feature 535): the tutorial instruction, the
    /// failure explanation, the mode, the open levels with their stars, the band, the goal and the best stars. A change
    /// of the play (or of the level or the mode: a fresh opening) hides the hint, so the next press shows level 1.
    private func absorbProgress(_ core: CrystalQuarryExperienceCore) {
        let previous: CrystalQuarryExperienceCore? = latestCore
        absorbSaved(core, previous: previous)    // feature 537: the first core and a change of the choice are seen
        absorbReplay(core)
        if previous?.levelNumber != core.levelNumber { mirror.pickedLevel = core.levelNumber }
        var reopened: Bool = false
        if let previous, previous.levelNumber != core.levelNumber || previous.mode != core.mode { reopened = true }
        latestCore = core
        if let shown = hintPlay, shown != core.play || reopened { clearHint() }
        let tutorial: String? = core.tutorial == .done ? nil : core.tutorial.text
        if mirror.tutorialText != tutorial { mirror.tutorialText = tutorial }
        let explanation: String? = CrystalQuarryFailureExplanation(play: core.play)?.text
        if mirror.explanation != explanation { mirror.explanation = explanation }
        if mirror.mode != core.mode { mirror.mode = core.mode }
        let frontier: Int = core.progress.frontier
        if mirror.frontier != frontier { mirror.frontier = frontier }
        let picked: Int = min(max(mirror.pickedLevel, 1), max(frontier, 1))
        if mirror.pickedLevel != picked { mirror.pickedLevel = picked }
        var stars: [Int: Int] = [:]
        for (number, result) in core.progress.solved { stars[number] = result.stars }
        if mirror.stars != stars { mirror.stars = stars }
        let band: Int = CrystalQuarryProgress.band(of: core.levelNumber)
        if mirror.band != band { mirror.band = band }
        let best: Int = core.progress.stars(of: core.levelNumber)
        if mirror.bestStars != best { mirror.bestStars = best }
        let goal: String = CrystalQuarryMirror.goalText(certified: core.certifiedMoves.count)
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

    /// The hint texts of levels 1 … 3 of `play` from one search (`CrystalQuarryHints.hint(level:play:certified:)` at
    /// level 1 against the certified plan's moves `certified`): a select hint gives each level's text by
    /// `CrystalQuarryHint.selectText(level:plane:)`, a split (along the selected plane, the only plane a split hint
    /// names) or a lift hint by `CrystalQuarryHint.moveText(level:move:on:)` on the play's level — the texts
    /// `hint(level:play:certified:)` gives at each level, as the suggested action is the same at every level; a
    /// commit, stuck or retry hint reads the same at every level; nil when the play has no hint (won, or not under
    /// way). Runs off the main actor.
    nonisolated static func hintTexts(_ play: CrystalQuarryPlay, certified: [CrystalQuarryMove]) -> [String]? {
        guard let first = CrystalQuarryHints.hint(level: 1, play: play, certified: certified) else { return nil }
        var texts: [String] = []
        for level in 1...3 {
            var text: String?
            switch first.action {
            case .select(let plane)?:
                text = CrystalQuarryHint.selectText(level: level, plane: plane)
            case .split(let cell)?:
                text = CrystalQuarryHint.moveText(level: level, move: .split(cell, play.selected), on: play.level)
            case .lift(let cell)?:
                text = CrystalQuarryHint.moveText(level: level, move: .lift(cell), on: play.level)
            default:
                text = nil
            }
            texts.append(text ?? first.text)
        }
        return texts
    }

    /// Shows the next hint level (1 → 2 → 3, then 3 again) for the current play ("Hint"); never sends an action. The
    /// search runs once per play in a detached task, never on the main actor or the frame: meanwhile the hint line
    /// reads ``searchingText`` (a press during the search raises the level it will show); the result is shown only
    /// when its generation is still current, and later levels come from the cache. During replay (feature 537) no
    /// search runs and the line reads ``noHintText``, as the core's `hint(level:)` is nil in replay.
    func showHint() {
        guard let core = latestCore else { return }
        let play: CrystalQuarryPlay = core.play
        if case .replay = core.mode {
            reveal(nil, level: 1, play: play)
            return
        }
        let certified: [CrystalQuarryMove] = core.certifiedMoves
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
            let texts: [String]? = CrystalQuarryPresenter.hintTexts(play, certified: certified)
            await self?.finishSearch(texts, play: play, generation: generation)
        }
    }

    /// Takes the hint texts searched for `play` by the search of `generation`: cached and shown when that generation is
    /// still current (a stale search changes nothing, not even the handle of a newer search).
    private func finishSearch(_ texts: [String]?, play: CrystalQuarryPlay, generation: Int) {
        guard generation == hintGeneration, hintPlay == play else { return }
        hintSearch = nil
        hintCache = (play: play, texts: texts)
        reveal(texts, level: mirror.hintLevel, play: play)
    }

    /// Shows level `level` of `texts` for `play`, or ``noHintText`` (level 0) when the play has no hint. Since feature
    /// 536 a newly shown hint (or the no-hint line) is announced as `state` (`hint(text:)`); the searching line is not.
    private func reveal(_ texts: [String]?, level: Int, play: CrystalQuarryPlay) {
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
            route(CrystalQuarryFeedbackPlan.hint(text: text))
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

    /// Plays the daily level of `date` (`mode.daily [year, month, day]`; the local calendar date by default; the core
    /// never reads a clock).
    @discardableResult
    func playDaily(port: ExperienceActionPort,
                   date: DateComponents = CrystalQuarryPresenter.today()) -> ActionResult {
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

    // MARK: Feedback and sound (feature 536, R02-G24-06)

    /// Plays `plan` through the feedback route and logs it (at most ``feedbackLogLimit``);
    /// ``CrystalQuarryFeedbackPlan/none`` does nothing. The haptic is always played; the announcement is posted when
    /// `CrystalQuarryFeedbackPlan.speaks(_:at:lastOutcomeAt:)` allows it at the feedback clock's time (a `state` or
    /// `rejection` within 0.5 s of the last `outcome` is held: logged and felt, not spoken); an `outcome` records its
    /// time.
    func route(_ plan: CrystalQuarryFeedbackPlan) {
        guard plan != CrystalQuarryFeedbackPlan.none else { return }
        let now: Double = feedbackClock()
        if let haptic = plan.haptic { feedback.haptic(haptic) }
        if let text = plan.text, let kind = plan.kind {
            if CrystalQuarryFeedbackPlan.speaks(kind, at: now, lastOutcomeAt: lastOutcomeAt) {
                feedback.announce(text, kind: kind)
            } else {
                heldAnnouncements += 1
            }
            if kind == .outcome { lastOutcomeAt = now }
        }
        feedbackLog.append(CrystalQuarryFeedbackEntry(plan))
        if feedbackLog.count > Self.feedbackLogLimit {
            feedbackLog.removeFirst(feedbackLog.count - Self.feedbackLogLimit)
        }
    }

    /// Takes a new core into the feedback and the sound, once per core (from the frame or the description): routes the
    /// plan of the change from the latest core, plays the cursor cell's audition after accepted player records (a
    /// split, take-back, lift, put-back, commit, undo or redo, and a plane selection or rotation, which can change
    /// whether the player can act) of the same play, and offers the ambient recipe when a level or mode opened or the
    /// recipe changed. The first core only offers its recipe, so the sound never holds the placeholder. Runs before
    /// ``absorbProgress(_:)``, which takes the core as the latest.
    private func absorbFeedback(_ core: CrystalQuarryExperienceCore) {
        guard let previous = latestCore else {
            sound.offer(Self.recipe(core))
            return
        }
        guard previous != core else { return }
        let plan: CrystalQuarryFeedbackPlan = CrystalQuarryFeedbackPlan.after(old: previous, new: core)
        route(plan)
        let opened: Bool = previous.levelNumber != core.levelNumber || previous.mode != core.mode
            || plan.trigger == CrystalQuarryFeedbackPlan.levelTrigger
        if !opened, mirror.soundOn, Self.addsPlayerRecord(from: previous.play, to: core.play) {
            sound.audition(Self.audition(cell: mirror.cursor, play: core.play))
        }
        if opened || Self.recipe(previous) != Self.recipe(core) { sound.offer(Self.recipe(core)) }
    }

    /// Whether `new` is `old` (the same level) plus records of which at least one is a player record (a plane
    /// selection or rotation included; `CrystalQuarryFeedbackPlan.control(of:)` names it).
    static func addsPlayerRecord(from old: CrystalQuarryPlay, to new: CrystalQuarryPlay) -> Bool {
        let oldRecords: [CrystalQuarryRecord] = old.records
        let newRecords: [CrystalQuarryRecord] = new.records
        guard old.level == new.level, newRecords.count > oldRecords.count,
              newRecords.starts(with: oldRecords) else { return false }
        for record in newRecords.dropFirst(oldRecords.count)
        where CrystalQuarryFeedbackPlan.control(of: record.kind) != nil {
            return true
        }
        return false
    }

    /// The ambient recipe of `core`: its target gems exposed, energy left, actions left and stage.
    static func recipe(_ core: CrystalQuarryExperienceCore) -> AmbientLoopRecipe {
        CrystalQuarrySoundRecipe.recipe(play: core.play)
    }

    /// The audition of `cell` in `play`: `CrystalQuarryAudition.of(column:canAct:)` of its column and whether the
    /// player can act on its piece now.
    static func audition(cell: CrystalQuarryCell, play: CrystalQuarryPlay) -> CrystalQuarryAudition {
        CrystalQuarryAudition.of(column: cell.column, canAct: CrystalQuarryAudition.canAct(cell, play: play))
    }

    /// The audition of the panel's cursor cell; the first column's tone that cannot act while no play is followed.
    var cursorAudition: CrystalQuarryAudition {
        guard let play = mirror.play else { return CrystalQuarryAudition.of(column: 0, canAct: false) }
        return Self.audition(cell: mirror.cursor, play: play)
    }

    /// Moves the panel's cursor `columns` columns and `rows` rows, clamped to the lattice (presentation only: the
    /// column and row buttons and the adjustable column and row); when the cursor cell changed (once per move) and the
    /// sound is on, plays its audition (feature 536). Never announced; previews never come here.
    func moveCursor(columns: Int, rows: Int) {
        let before: CrystalQuarryCell = mirror.cursor
        if columns != 0 { mirror.moveColumn(columns) }
        if rows != 0 { mirror.moveRow(rows) }
        guard mirror.soundOn, mirror.cursor != before else { return }
        sound.audition(cursorAudition)
    }

    /// Turns the sound on or off (presentation only, saves nothing; never announced); turning it on plays the recipe
    /// of the current play. Since feature 537 the Sound button saves the choice through ``saveSound(on:port:)`` and the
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

    /// The summary element's words (feature 536): the mirror's summary of the latest core and the cursor cell.
    var summaryText: String { mirror.summary }

    // MARK: Persistence and replay (feature 537, R02-G24-07)

    /// The trigger of the dropped-results announcement in the feedback log (feature 537).
    static let droppedTrigger: String = "dropped"

    /// Whether the dropped-results announcement was made (once per presenter; feature 537).
    private(set) var droppedAnnounced: Bool = false

    /// Saves the sound choice through `settings.sound [1]` or `[0]` (feature 537) with ``send(_:_:port:)``, so a
    /// refusal is worded and logged; the change taken in turns the loop on or off (``absorbSaved(_:previous:)``
    /// applies `core.soundOn`). Never announced.
    @discardableResult
    func saveSound(on: Bool, port: ExperienceActionPort) -> ActionResult {
        send("settings.sound", [on ? 1 : 0], port: port)
    }

    /// Starts the replay of the current level's verified result (`replay.start [level]`; refused in words without
    /// one; during a replay it restarts it).
    @discardableResult
    func startReplay(port: ExperienceActionPort) -> ActionResult {
        let level: Int = latestCore?.levelNumber ?? mirror.levelNumber
        return send("replay.start", [Double(level)], port: port)
    }

    /// Applies the next action of the running replay (`replay.step`; refused in words after the last, once the play
    /// is won or outside replay).
    @discardableResult
    func stepReplay(port: ExperienceActionPort) -> ActionResult {
        send("replay.step", [], port: port)
    }

    /// Stops the running replay and returns to the campaign at that level, or the frontier when it is not open
    /// (`replay.stop`; refused in words outside replay).
    @discardableResult
    func stopReplay(port: ExperienceActionPort) -> ActionResult {
        send("replay.stop", [], port: port)
    }

    /// The words for `count` saved results a restore could not check and removed (feature 537): "n saved results
    /// could not be checked and were removed.", "1 saved result could not be checked and was removed."; empty for 0 or
    /// fewer.
    static func droppedText(_ count: Int) -> String {
        if count <= 0 { return "" }
        if count == 1 { return "1 saved result could not be checked and was removed." }
        return "\(count) saved results could not be checked and were removed."
    }

    /// The plan of `count` dropped results (feature 537): kind `state` with ``droppedText(_:)``, no haptic, trigger
    /// ``droppedTrigger``; `CrystalQuarryFeedbackPlan.none` for 0 or fewer.
    static func droppedPlan(_ count: Int) -> CrystalQuarryFeedbackPlan {
        guard count > 0 else { return CrystalQuarryFeedbackPlan.none }
        return CrystalQuarryFeedbackPlan(text: droppedText(count), kind: .state, haptic: nil, trigger: droppedTrigger)
    }

    /// Takes the saved parts of `core` in (feature 537): the saved sound choice when the first core arrives (the
    /// experience opens or is restored: `previous` is nil) or the choice changes, and the dropped results announced
    /// once through the feedback route (``droppedPlan(_:)``). `previous` is the core taken in before `core`.
    private func absorbSaved(_ core: CrystalQuarryExperienceCore, previous: CrystalQuarryExperienceCore?) {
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

    /// Takes the replay state of `core` into the mirror (feature 537): Replay is offered for a level with a verified
    /// result that has a trace, outside replay; during replay the position is the core's trace actions applied of the
    /// trace's actions.
    private func absorbReplay(_ core: CrystalQuarryExperienceCore) {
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
