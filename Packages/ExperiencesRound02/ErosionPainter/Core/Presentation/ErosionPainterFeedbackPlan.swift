// ErosionPainterFeedbackPlan — feature 526 (R02-G23-06) T-R02G2306-003 (FR-R02G2306-001, 002, 003, 005;
// SC-R02G2306-002; clarifications Q1, Q2, Q4; contracts/api.md; data-model.md). The VoiceOver announcement, the haptic
// and the trigger of one change of Erosion Painter, as a pure function of the core before and after accepted actions
// (or of a refusal's reason code, or of a revealed hint's text), and the words of the panel's summary element. The
// presenter only routes the plan through the shared feedback route (the person's haptics switch, the shared planners'
// rate limits); a plan never changes state. Modelled on feature 516's `MyceliumArchitectFeedbackPlan`.
//
// Words: cells as "(c, r)" (`ErosionPainterCell.words`). The progress that follows every accepted raise, lower,
// spillway, rain and clear, undo and redo is " t of n canyon cells on target, running now would win, a actions left."
// ("… would fail" when the play's report fails; "1 action left" for one) — n the level's canyon cells and t those on
// target in the play's report of the current arrangement, counted as the level's progress words count them
// (``ErosionPainterFeedbackPlan/canyonOnTarget(_:)``).
//
// Mode, tutorial, stars and band come from feature 525's adapter state on the cores: `mode`, `tutorial`,
// `certifiedActionCount` (the certified plan's arrangement actions the stars count against) and `band`
// (`ErosionPainterProgress.band(of:)`).
//
// Classification of `after(old:new:)`, first match wins:
//   1. a level or mode change: the level number or `mode` differs, or the play was replaced by another one that is
//      not the old play plus one or more records (`level.next`, `level.select`, `mode.*` open a fresh play) →
//      `level`, "Level n, band b, <campaign|practice|daily>." plus " " and the tutorial instruction with a full stop
//      while the new core's `tutorial` is not done; no haptic; trigger "level";
//   2. accepted actions: the play gained records of which at least one is a player record (raise, lower, spillway,
//      rain, clearRain, run, undo or redo); the trigger is the control of the last such record ("cell.raise",
//      "cell.lower", "cell.spillway", "cell.rain", "cell.clear", "erosion.run", "play.undo", "play.redo"):
//        a new end (the stage became won or failed; the run always ends the level and plans only its outcome, and so
//        does a redo that restores a won or failed moment):
//          won: `outcome`, "The water carves the target canyon. Level won spending a actions, k of 3 stars."
//               (practice: "… Level won spending a actions."; "1 action" for one), haptic `success`; a is
//               `ErosionPainterProgress.actionsSpent(_:)` and k `ErosionPainterProgress.stars(actionsSpent:certified:)`
//               against the new core's `certifiedActionCount`;
//          failed: `outcome`, the failure explanation of feature 525 (the new core's `failureExplanation?.text`, its
//               advice alone when there is none), haptic `warning`;
//        otherwise, for one player record by its kind: "Raised (c, r).", "Lowered (c, r).", "Spillway cut at (c, r).",
//        "Rain cloud placed at (c, r).", "Rain cloud cleared from (c, r).", "Undone.", "Redone."; several player
//        records the progress alone; each followed by the progress, `state`, haptic `selection` (an undo out of a
//        failed play returns it to playing and is a `state`);
//   3. the same untouched play (no arrangement action, run, undo or redo recorded) reopened with its tutorial shown
//      again (the new core's `tutorial` is the level's initial step, not done, and differs from the old core's) → the
//      `level` plan of case 1;
//   4. otherwise (nothing changed, only event records added, the tutorial dismissed, or only the shown epoch changed:
//      `erosion.show`) → ``ErosionPainterFeedbackPlan/none``.
// The panel's cursor, the tool, previews, the shown epoch, inspections and the view are presentation only and plan
// nothing. A revealed hint is `hint(text:)`: `state` with the hint's words, no haptic, trigger "hint". A refusal is
// `refused(code:)`: `rejection`, haptic `error`, the trigger the bare code; its sentence is the presenter's refusal
// words (until now `ErosionPainterMirror.refusalText(code:)`) with the first letter capitalised and a full stop.
// Integers only; no clock, no randomness.
//
// Feature 527 (R02-G23-07) T-R02G2307-003 (FR-R02G2307-004; clarifications Q2, Q4): the replay refusals have their
// words ("There is no saved solution to replay for this level." for `r02-g23.no-replay`, "The replay is over." for
// `r02-g23.replay-end`, "Stop the replay first." for `r02-g23.replay`); a `replay.step` adds one record to the same
// play, so it is announced like the action it applies (case 2, the trigger that action's control), and `replay.start`
// and `replay.stop` open a fresh play (case 1, mode "replay" or "campaign"); a replayed win claims no stars (replay
// never awards them, `ErosionPainterMode.awardsStars`). The results a restore dropped are said once by
// ``ErosionPainterFeedbackPlan/droppedText(_:)`` ("n saved results could not be checked and were removed.", "1 saved
// result could not be checked and was removed.") as a `state` plan (``ErosionPainterFeedbackPlan/dropped(count:)``).
import Foundation
import VisualCoreSimulation

/// The announcement (text and kind), the haptic and the trigger of one change of Erosion Painter (feature 526,
/// clarifications Q1, Q2). Texts are plain English with whole numbers, built from the cores alone so tests compare
/// them exactly.
public struct ErosionPainterFeedbackPlan: Sendable, Equatable {
    /// The text VoiceOver speaks, or nil when nothing is announced.
    public let text: String?
    /// The announcement kind, or nil when nothing is announced.
    public let kind: AnnouncementKind?
    /// The haptic to play, or nil for none.
    public let haptic: HapticKind?
    /// What caused the plan, for the feedback log: the control ("cell.raise", "play.undo", …), the bare refusal code,
    /// "hint" or "level"; empty for ``none``.
    public let trigger: String

    /// A plan of the given parts (not checked; the factory functions keep text and kind together).
    public init(text: String?, kind: AnnouncementKind?, haptic: HapticKind?, trigger: String) {
        self.text = text
        self.kind = kind
        self.haptic = haptic
        self.trigger = trigger
    }

    /// No announcement, no haptic and an empty trigger: nothing to say.
    public static let none = ErosionPainterFeedbackPlan(text: nil, kind: nil, haptic: nil, trigger: "")

    /// The opening sentence of a win: "The water carves the target canyon."
    public static let wonText: String = "The water carves the target canyon."

    /// The sentence of a refusal whose code has no words of its own: "That action is not available now."
    public static let defaultRefusalText: String = "That action is not available now."

    /// The engine's prefix of a refusal that the core itself returned (`action.rule.<code>`).
    public static let rulePrefix: String = "action.rule."

    /// The trigger of a level or mode change.
    public static let levelTrigger: String = "level"

    /// The trigger of a revealed hint.
    public static let hintTrigger: String = "hint"

    /// The plan for the change from `old` to `new` (see the file header for the order of the cases and the exact
    /// texts): reads the cores' play, level number, `mode`, `tutorial`, `certifiedActionCount` and `band` (feature
    /// 525). Reads only.
    ///
    /// - Parameters:
    ///   - old: the core before the change.
    ///   - new: the core after it.
    public static func after(old: ErosionPainterExperienceCore,
                             new: ErosionPainterExperienceCore) -> ErosionPainterFeedbackPlan {
        let oldRecords: [ErosionPainterRecord] = old.play.records
        let newRecords: [ErosionPainterRecord] = new.play.records
        let extended: Bool = old.play.level == new.play.level
            && newRecords.count > oldRecords.count
            && Array(newRecords.prefix(oldRecords.count)) == oldRecords
        let sameLevel: Bool = old.levelNumber == new.levelNumber && old.mode == new.mode
        if !sameLevel || (old.play != new.play && !extended) {
            return levelPlan(new)
        }
        if extended {
            let added: [ErosionPainterRecord] = Array(newRecords.dropFirst(oldRecords.count))
            var players: [ErosionPainterRecord] = []
            for record in added where control(of: record.kind) != nil { players.append(record) }
            guard !players.isEmpty else { return .none }
            return playPlan(old: old, new: new, players: players)
        }
        if old.play == new.play && old.tutorial != new.tutorial
            && new.tutorial == ErosionPainterTutorialStep.initial(level: new.levelNumber)
            && new.tutorial != .done && !hasPlayerRecords(new.play) {
            return levelPlan(new)
        }
        return .none
    }

    /// The plan of a refused action with reason code `code` (bare, "r02-g23.budget", or as the engine reports it,
    /// "action.rule.r02-g23.budget"): kind `rejection`, haptic `error`, text ``refusalText(code:)``, trigger the bare
    /// code.
    public static func refused(code: String) -> ErosionPainterFeedbackPlan {
        ErosionPainterFeedbackPlan(text: refusalText(code: code), kind: .rejection, haptic: .error,
                                   trigger: bareCode(code))
    }

    /// `code` without the engine's ``rulePrefix``.
    public static func bareCode(_ code: String) -> String {
        code.hasPrefix(rulePrefix) ? String(code.dropFirst(rulePrefix.count)) : code
    }

    /// The words of a refusal with reason code `code`, also shown by the panel (clarification Q1, word for word): the
    /// presenter's refusal words with the first letter capitalised and a full stop. The engine's ``rulePrefix`` is read
    /// as the bare code: "The play is over: undo a failed run or go to the next level." (`r02-g23.stage`), "That cell
    /// cannot be changed that way (off the board, not editable, above the ceiling, below the floor, no reserve left,
    /// an outlet, off the rain sites, already rained on, the cloud limit reached or no cloud to clear), or there is
    /// nothing to undo or redo." (`r02-g23.action`), "No actions are left: run the erosion or undo a change."
    /// (`r02-g23.budget`), "The play changed before the action arrived." (`r02-g23.stale`), "The next level could not
    /// be made." (`r02-g23.level`, `r02-g23.generation`), "That level is not open yet." (`r02-g23.locked`), "That date
    /// cannot be used." (`r02-g23.date`), "The column, row and epoch must be whole numbers." (`r02-g23.not-whole`),
    /// "Only the epochs the erosion has run can be shown." (`r02-g23.epoch`); since feature 527 "There is no saved
    /// solution to replay for this level." (`r02-g23.no-replay`), "The replay is over." (`r02-g23.replay-end`) and
    /// "Stop the replay first." (`r02-g23.replay`); any other code (the kernel's `newer-schema`, `malformed`,
    /// `witness`, the engine's own codes such as `action.out-of-range`) ``defaultRefusalText``.
    public static func refusalText(code: String) -> String {
        switch bareCode(code) {
        case ErosionPainterError.stage.reasonCode:
            return "The play is over: undo a failed run or go to the next level."
        case ErosionPainterError.action("").reasonCode:
            return "That cell cannot be changed that way (off the board, not editable, above the ceiling, below the "
                + "floor, no reserve left, an outlet, off the rain sites, already rained on, the cloud limit reached "
                + "or no cloud to clear), or there is nothing to undo or redo."
        case ErosionPainterError.budget.reasonCode: return "No actions are left: run the erosion or undo a change."
        case ErosionPainterError.stale.reasonCode: return "The play changed before the action arrived."
        case ErosionPainterError.level("").reasonCode, ErosionPainterError.generation(0).reasonCode:
            return "The next level could not be made."
        case ErosionPainterExperienceRule.locked: return "That level is not open yet."
        case ErosionPainterExperienceRule.date: return "That date cannot be used."
        case ErosionPainterExperienceRule.notWhole: return "The column, row and epoch must be whole numbers."
        case ErosionPainterExperienceRule.epoch: return "Only the epochs the erosion has run can be shown."
        // Feature 527: the replay refusals.
        case ErosionPainterExperienceRule.noReplay: return "There is no saved solution to replay for this level."
        case ErosionPainterExperienceRule.replayEnd: return "The replay is over."
        case ErosionPainterExperienceRule.replay: return "Stop the replay first."
        default: return defaultRefusalText
        }
    }

    /// The trigger of the dropped-results announcement (feature 527).
    public static let droppedTrigger: String = "reconciliation"

    /// The words for `count` saved results a restore could not check and removed (feature 527, clarification Q2):
    /// "n saved results could not be checked and were removed." ("1 saved result could not be checked and was
    /// removed." for one); empty for 0 or fewer.
    public static func droppedText(_ count: Int) -> String {
        if count <= 0 { return "" }
        if count == 1 { return "1 saved result could not be checked and was removed." }
        return "\(count) saved results could not be checked and were removed."
    }

    /// The plan of `count` dropped results (feature 527): kind `state` with ``droppedText(_:)``, no haptic, trigger
    /// ``droppedTrigger``; ``none`` for 0 or fewer.
    public static func dropped(count: Int) -> ErosionPainterFeedbackPlan {
        guard count > 0 else { return .none }
        return ErosionPainterFeedbackPlan(text: droppedText(count), kind: .state, haptic: nil, trigger: droppedTrigger)
    }

    /// The plan of a revealed hint (clarification Q1): kind `state` with the hint's words `text`, no haptic, trigger
    /// "hint".
    public static func hint(text: String) -> ErosionPainterFeedbackPlan {
        ErosionPainterFeedbackPlan(text: text, kind: .state, haptic: nil, trigger: hintTrigger)
    }

    /// The words of the panel's summary element (clarification Q4): "a actions left. <the progress in words>. Cursor:
    /// <the cursor cell in words>. Shown: epoch e of E. Level n, band b."
    ///
    /// The progress is ``progressWords(_:)`` capitalised (the level's progress words and whether running now would
    /// win); the cursor cell is the level's cell words of `cursor` ("(2, 1): height 10, drains west, flow 0, canyon
    /// target 2"; "(c, r): off the board" for a cell off the board); e is the core's shown epoch and E the report's
    /// epochs run; n and b the core's level number and `band`. "1 action left" for one. A pure function of the core
    /// and the cursor.
    public static func summaryText(core: ErosionPainterExperienceCore, cursor: ErosionPainterCell) -> String {
        let play: ErosionPainterPlay = core.play
        return capitalised(actionsLeftWords(play.actionsLeft)) + ". " + capitalised(progressWords(play))
            + ". Cursor: " + play.level.cellDescription(cursor, arrangement: play.arrangement, report: play.report)
            + ". Shown: epoch \(core.shownEpoch) of \(play.report.epochs.count). Level \(core.levelNumber), band "
            + "\(core.band)."
    }

    /// The name of a mode in a level announcement: "campaign", "practice" or "daily" (feature 525), or "replay"
    /// (feature 527, T-R02G2307-002).
    public static func modeName(_ mode: ErosionPainterMode) -> String {
        switch mode {
        case .campaign: "campaign"
        case .practice: "practice"
        case .daily: "daily"
        case .replay: "replay"
        }
    }

    /// The canyon cells on target in the play's report of the current arrangement, 0 … the level's canyon cells,
    /// counted as the level's progress words count them (`ErosionPainterLevel.progressDescription(report:
    /// actionsLeft:)`): a canyon cell is on target when it drains toward its target on the final heights and its final
    /// height is within the depth tolerance of its target.
    public static func canyonOnTarget(_ play: ErosionPainterPlay) -> Int {
        let level: ErosionPainterLevel = play.level
        let report: ErosionPainterReport = play.report
        var count: Int = 0
        for target in level.canyon {
            let row: Int = target.cell.row
            let column: Int = target.cell.column
            if report.finalDrains[row][column] == .toward(target.drain)
                && abs(report.finalHeights[row][column] - target.targetHeight) <= level.depthTolerance {
                count += 1
            }
        }
        return count
    }

    /// The progress in words, without the actions: the level's own progress words
    /// (`ErosionPainterLevel.progressDescription(report:actionsLeft:)`) without their closing actions left, which the
    /// summary says first, then "; running now would win", or "; running now would fail" and, unless the level's words
    /// already name it (a worn ridge), ": " and the failure in the level's words.
    public static func progressWords(_ play: ErosionPainterPlay) -> String {
        var words: String = play.level.progressDescription(report: play.report, actionsLeft: play.actionsLeft)
        let suffix: String = "; " + actionsLeftWords(play.actionsLeft)
        if words.hasSuffix(suffix) { words = String(words.dropLast(suffix.count)) }
        guard let failure = play.report.failure else { return words + "; running now would win" }
        if case .ridge = failure { return words + "; running now would fail" }
        return words + "; running now would fail: " + play.level.failureDescription(failure)
    }

    /// The control of a player record kind ("cell.raise", "cell.lower", "cell.spillway", "cell.rain", "cell.clear",
    /// "erosion.run", "play.undo", "play.redo"); nil for an event record.
    public static func control(of kind: ErosionPainterRecord.Kind) -> String? {
        switch kind {
        case .raise: "cell.raise"
        case .lower: "cell.lower"
        case .spillway: "cell.spillway"
        case .rain: "cell.rain"
        case .clearRain: "cell.clear"
        case .run: "erosion.run"
        case .undo: "play.undo"
        case .redo: "play.redo"
        case .begin, .dismissTutorial, .pause, .resume, .showResult: nil
        }
    }

    /// "a actions left" ("1 action left" for one).
    static func actionsLeftWords(_ count: Int) -> String {
        count == 1 ? "1 action left" : "\(count) actions left"
    }

    /// "a actions" ("1 action" for one).
    static func actionsWords(_ count: Int) -> String {
        count == 1 ? "1 action" : "\(count) actions"
    }

    /// The progress after an accepted action: "t of n canyon cells on target, running now would win, a actions left."
    /// ("… would fail" when the play's report fails).
    static func progress(_ play: ErosionPainterPlay) -> String {
        let verdict: String = play.report.wins ? "running now would win" : "running now would fail"
        return "\(canyonOnTarget(play)) of \(play.level.canyon.count) canyon cells on target, " + verdict + ", "
            + actionsLeftWords(play.actionsLeft) + "."
    }

    /// `text` with its first character upper-cased.
    static func capitalised(_ text: String) -> String {
        guard let first = text.first else { return text }
        return first.uppercased() + text.dropFirst()
    }

    /// `text` ending in a full stop (one added unless it already ends in ".", "!" or "?"); empty stays empty.
    static func sentence(_ text: String) -> String {
        guard let last = text.last else { return text }
        return last == "." || last == "!" || last == "?" ? text : text + "."
    }

    /// Whether `play` recorded a raise, lower, spillway, rain or clearRain action, a run, an undo or a redo.
    static func hasPlayerRecords(_ play: ErosionPainterPlay) -> Bool {
        for record in play.records where control(of: record.kind) != nil { return true }
        return false
    }

    /// The `level` plan of `core`: "Level n, band b, <mode>." from its level number, `band` and `mode`, and its
    /// tutorial instruction (with a full stop) while its `tutorial` is not done.
    static func levelPlan(_ core: ErosionPainterExperienceCore) -> ErosionPainterFeedbackPlan {
        var text: String = "Level \(core.levelNumber), band \(core.band), " + modeName(core.mode) + "."
        if core.tutorial != .done { text += " " + sentence(core.tutorial.text) }
        return ErosionPainterFeedbackPlan(text: text, kind: .level, haptic: nil, trigger: levelTrigger)
    }

    /// The `outcome` plan of `core`'s ended play: the win with its actions spent (and stars against its
    /// `certifiedActionCount` when its `mode` awards them: campaign and daily, never practice or replay — feature 527),
    /// haptic `success`; or its `failureExplanation`, haptic `warning`.
    static func outcomePlan(_ core: ErosionPainterExperienceCore, trigger: String) -> ErosionPainterFeedbackPlan {
        let play: ErosionPainterPlay = core.play
        if play.stage == .won {
            let spent: Int = ErosionPainterProgress.actionsSpent(play)
            var text: String = wonText + " Level won spending " + actionsWords(spent)
            if core.mode.awardsStars {
                let stars: Int = ErosionPainterProgress.stars(actionsSpent: spent, certified: core.certifiedActionCount)
                text += ", \(stars) of 3 stars"
            }
            return ErosionPainterFeedbackPlan(text: text + ".", kind: .outcome, haptic: .success, trigger: trigger)
        }
        let text: String = core.failureExplanation?.text ?? ErosionPainterFailureExplanation.advice
        return ErosionPainterFeedbackPlan(text: text, kind: .outcome, haptic: .warning, trigger: trigger)
    }

    /// The first sentence of one accepted `record`: "Raised (c, r).", "Lowered (c, r).", "Spillway cut at (c, r).",
    /// "Rain cloud placed at (c, r).", "Rain cloud cleared from (c, r).", "Undone." or "Redone."; empty for any other
    /// kind or a record without its action.
    static func changeWords(record: ErosionPainterRecord) -> String {
        switch record.kind {
        case .undo: return "Undone."
        case .redo: return "Redone."
        case .raise:
            guard case .raise(let cell)? = record.action else { return "" }
            return "Raised " + cell.words + "."
        case .lower:
            guard case .lower(let cell)? = record.action else { return "" }
            return "Lowered " + cell.words + "."
        case .spillway:
            guard case .spillway(let cell)? = record.action else { return "" }
            return "Spillway cut at " + cell.words + "."
        case .rain:
            guard case .rain(let cell)? = record.action else { return "" }
            return "Rain cloud placed at " + cell.words + "."
        case .clearRain:
            guard case .clearRain(let cell)? = record.action else { return "" }
            return "Rain cloud cleared from " + cell.words + "."
        case .run, .begin, .dismissTutorial, .pause, .resume, .showResult: return ""
        }
    }

    /// The plan of the accepted player records `players` that took `old` to `new`.
    static func playPlan(old: ErosionPainterExperienceCore, new: ErosionPainterExperienceCore,
                         players: [ErosionPainterRecord]) -> ErosionPainterFeedbackPlan {
        let play: ErosionPainterPlay = new.play
        let trigger: String = players.last.flatMap { control(of: $0.kind) } ?? ""
        if play.stage != old.play.stage && (play.stage == .won || play.stage == .failed) {
            return outcomePlan(new, trigger: trigger)
        }
        let first: String = players.count == 1 ? changeWords(record: players[0]) : ""
        let text: String = first.isEmpty ? progress(play) : first + " " + progress(play)
        return ErosionPainterFeedbackPlan(text: text, kind: .state, haptic: .selection, trigger: trigger)
    }
}
