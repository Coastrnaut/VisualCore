// MyceliumArchitectFeedbackPlan — feature 516 (R02-G22-06) T-R02G2206-003 (FR-R02G2206-001, 002, 003, 005;
// SC-R02G2206-002; clarifications Q1, Q2, Q4; contracts/api.md; data-model.md). The VoiceOver announcement, the haptic
// and the trigger of one change of Mycelium Architect, as a pure function of the core before and after accepted
// actions (or of a refusal's reason code, or of a revealed hint's text), and the words of the panel's summary element.
// The presenter only routes the plan through the shared feedback route (the person's haptics switch, the shared
// planners' rate limits); a plan never changes state. Modelled on feature 506's `BinaryGardensFeedbackPlan`.
//
// Words: cells as "(c, r)" (`MyceliumArchitectCell.words`), directions by compass name
// (`MyceliumArchitectDirection.words`), terminals counted from 1. The progress that follows every accepted nutrient,
// blocker, clear, seed and unseed, undo and redo is " t of n terminals reached, running now would win, a actions
// left." ("… would fail" when the play's report fails; "1 action left" for one) — n the level's terminals and t those
// the play's report of the current arrangement reaches (``MyceliumArchitectFeedbackPlan/terminalsReached(_:)``).
//
// Mode, tutorial, stars and band come from feature 515's adapter state on the cores: `mode`, `tutorial`,
// `certifiedActionCount` (the certified plan's arrangement actions the stars count against) and `band`
// (`MyceliumArchitectProgress.band(of:)`).
//
// Classification of `after(old:new:)`, first match wins:
//   1. a level or mode change: the level number or `mode` differs, or the play was replaced by another one that is
//      not the old play plus one or more records (`level.next`, `level.select`, `mode.*` open a fresh play) →
//      `level`, "Level n, band b, <campaign|practice|daily>." plus " " and the tutorial instruction with a full stop
//      while the new core's `tutorial` is not done; no haptic; trigger "level";
//   2. accepted actions: the play gained records of which at least one is a player record (nutrient, blocker, clear,
//      seed, unseed, run, undo or redo); the trigger is the control of the last such record ("cell.nutrient",
//      "cell.blocker", "cell.clear", "root.seed", "root.unseed", "growth.run", "play.undo", "play.redo"):
//        a new end (the stage became won or failed; the run always ends the level and plans only its outcome, and so
//        does a redo that restores a won or failed moment):
//          won: `outcome`, "Every terminal reached within the limits. Level won spending a actions, k of 3 stars."
//               (practice: "… Level won spending a actions."; "1 action" for one), haptic `success`; a is
//               `MyceliumArchitectProgress.actionsSpent(_:)` and k
//               `MyceliumArchitectProgress.stars(actionsSpent:certified:)` against the new core's
//               `certifiedActionCount`;
//          failed: `outcome`, the failure explanation of feature 515 (the new core's `failureExplanation?.text`, its
//               advice alone when there is none), haptic `warning`;
//        otherwise, for one player record by its kind: "Nutrient placed at (c, r).", "Blocker placed at (c, r).",
//        "Cleared (c, r).", "Filament seeded to the <direction>.", "Filament to the <direction> removed.", "Undone.",
//        "Redone."; several player records the progress alone; each followed by the progress, `state`, haptic
//        `selection` (an undo out of a failed play returns it to playing and is a `state`);
//   3. the same untouched play (no arrangement action, run, undo or redo recorded) reopened with its tutorial shown
//      again (the new core's `tutorial` is the level's initial step, not done, and differs from the old core's) → the
//      `level` plan of case 1;
//   4. otherwise (nothing changed, only event records added, the tutorial dismissed, or only the shown pulse changed:
//      `growth.show`) → ``MyceliumArchitectFeedbackPlan/none``.
// The panel's cursor and direction, the tool, previews, the shown pulse, inspections and the view are presentation
// only and plan nothing. A revealed hint is `hint(text:)`: `state` with the hint's words, no haptic, trigger "hint". A
// refusal is `refused(code:)`: `rejection`, haptic `error`, the trigger the bare code; its sentence is the presenter's
// refusal words (until now `MyceliumArchitectMirror.refusalText(code:)`, which forwards here) with the first letter
// capitalised and a full stop. Integers only; no clock, no randomness.
//
// Feature 517 (R02-G22-07) T-R02G2207-003 (FR-R02G2207-004; clarifications Q2, Q4): the replay refusals have their words
// ("There is no saved solution to replay for this level." for `r02-g22.no-replay`, "The replay is over." for
// `r02-g22.replay-end`, "Stop the replay first." for `r02-g22.replay`); a `replay.step` adds one record to the same
// play, so it is announced like the action it applies (case 2, the trigger that action's control), and `replay.start`
// and `replay.stop` open a fresh play (case 1, mode "replay" or "campaign"); a replayed win claims no stars (replay
// never awards them, `MyceliumArchitectMode.awardsStars`). The results a restore dropped are said once by
// ``MyceliumArchitectFeedbackPlan/droppedText(_:)`` ("n saved results could not be checked and were removed.", "1 saved
// result could not be checked and was removed.") as a `state` plan (``MyceliumArchitectFeedbackPlan/dropped(count:)``).
import Foundation
import VisualCoreSimulation

/// The announcement (text and kind), the haptic and the trigger of one change of Mycelium Architect (feature 516,
/// clarifications Q1, Q2). Texts are plain English with whole numbers, built from the cores alone so tests compare
/// them exactly.
public struct MyceliumArchitectFeedbackPlan: Sendable, Equatable {
    /// The text VoiceOver speaks, or nil when nothing is announced.
    public let text: String?
    /// The announcement kind, or nil when nothing is announced.
    public let kind: AnnouncementKind?
    /// The haptic to play, or nil for none.
    public let haptic: HapticKind?
    /// What caused the plan, for the feedback log: the control ("cell.nutrient", "play.undo", …), the bare refusal
    /// code, "hint" or "level"; empty for ``none``.
    public let trigger: String

    /// A plan of the given parts (not checked; the factory functions keep text and kind together).
    public init(text: String?, kind: AnnouncementKind?, haptic: HapticKind?, trigger: String) {
        self.text = text
        self.kind = kind
        self.haptic = haptic
        self.trigger = trigger
    }

    /// No announcement, no haptic and an empty trigger: nothing to say.
    public static let none = MyceliumArchitectFeedbackPlan(text: nil, kind: nil, haptic: nil, trigger: "")

    /// The opening sentence of a win: "Every terminal reached within the limits."
    public static let wonText: String = "Every terminal reached within the limits."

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
    /// 515). Reads only.
    ///
    /// - Parameters:
    ///   - old: the core before the change.
    ///   - new: the core after it.
    public static func after(old: MyceliumArchitectExperienceCore,
                             new: MyceliumArchitectExperienceCore) -> MyceliumArchitectFeedbackPlan {
        let oldRecords: [MyceliumArchitectRecord] = old.play.records
        let newRecords: [MyceliumArchitectRecord] = new.play.records
        let extended: Bool = old.play.level == new.play.level
            && newRecords.count > oldRecords.count
            && Array(newRecords.prefix(oldRecords.count)) == oldRecords
        let sameLevel: Bool = old.levelNumber == new.levelNumber && old.mode == new.mode
        if !sameLevel || (old.play != new.play && !extended) {
            return levelPlan(new)
        }
        if extended {
            let added: [MyceliumArchitectRecord] = Array(newRecords.dropFirst(oldRecords.count))
            var players: [MyceliumArchitectRecord] = []
            for record in added where control(of: record.kind) != nil { players.append(record) }
            guard !players.isEmpty else { return .none }
            return playPlan(old: old, new: new, players: players)
        }
        if old.play == new.play && old.tutorial != new.tutorial
            && new.tutorial == MyceliumArchitectTutorialStep.initial(level: new.levelNumber)
            && new.tutorial != .done && !hasPlayerRecords(new.play) {
            return levelPlan(new)
        }
        return .none
    }

    /// The plan of a refused action with reason code `code` (bare, "r02-g22.budget", or as the engine reports it,
    /// "action.rule.r02-g22.budget"): kind `rejection`, haptic `error`, text ``refusalText(code:)``, trigger the bare
    /// code.
    public static func refused(code: String) -> MyceliumArchitectFeedbackPlan {
        MyceliumArchitectFeedbackPlan(text: refusalText(code: code), kind: .rejection, haptic: .error,
                                      trigger: bareCode(code))
    }

    /// `code` without the engine's ``rulePrefix``.
    public static func bareCode(_ code: String) -> String {
        code.hasPrefix(rulePrefix) ? String(code.dropFirst(rulePrefix.count)) : code
    }

    /// The words of a refusal with reason code `code`, also shown by the panel (clarification Q1, word for word): the
    /// presenter's refusal words with the first letter capitalised and a full stop. The engine's ``rulePrefix`` is read
    /// as the bare code: "The play is over: undo a failed run or go to the next level." (`r02-g22.stage`), "That cell
    /// or direction cannot be changed that way (off the board, not empty, not a site, a limit reached, a starting seed
    /// or nothing to clear), or there is nothing to undo or redo." (`r02-g22.action`), "No actions are left: run the
    /// growth or undo a change." (`r02-g22.budget`), "The play changed before the action arrived." (`r02-g22.stale`),
    /// "The next level could not be made." (`r02-g22.level`, `r02-g22.generation`), "That level is not open yet."
    /// (`r02-g22.locked`), "That date cannot be used." (`r02-g22.date`), "The column, row, direction and pulse must be
    /// whole numbers." (`r02-g22.not-whole`), "Only the pulses the growth has run can be shown." (`r02-g22.pulse`);
    /// since feature 517 "There is no saved solution to replay for this level." (`r02-g22.no-replay`), "The replay is
    /// over." (`r02-g22.replay-end`) and "Stop the replay first." (`r02-g22.replay`); any other code (the kernel's `newer-schema`, `malformed`, `witness`, the engine's own codes such as
    /// `action.out-of-range`) ``defaultRefusalText``.
    public static func refusalText(code: String) -> String {
        switch bareCode(code) {
        case MyceliumArchitectError.stage.reasonCode:
            return "The play is over: undo a failed run or go to the next level."
        case MyceliumArchitectError.action("").reasonCode:
            return "That cell or direction cannot be changed that way (off the board, not empty, not a site, a limit "
                + "reached, a starting seed or nothing to clear), or there is nothing to undo or redo."
        case MyceliumArchitectError.budget.reasonCode: return "No actions are left: run the growth or undo a change."
        case MyceliumArchitectError.stale.reasonCode: return "The play changed before the action arrived."
        case MyceliumArchitectError.level("").reasonCode, MyceliumArchitectError.generation(0).reasonCode:
            return "The next level could not be made."
        case MyceliumArchitectExperienceRule.locked: return "That level is not open yet."
        case MyceliumArchitectExperienceRule.date: return "That date cannot be used."
        case MyceliumArchitectExperienceRule.notWhole:
            return "The column, row, direction and pulse must be whole numbers."
        case MyceliumArchitectExperienceRule.pulse: return "Only the pulses the growth has run can be shown."
        // Feature 517: the replay refusals.
        case MyceliumArchitectExperienceRule.noReplay: return "There is no saved solution to replay for this level."
        case MyceliumArchitectExperienceRule.replayEnd: return "The replay is over."
        case MyceliumArchitectExperienceRule.replay: return "Stop the replay first."
        default: return defaultRefusalText
        }
    }

    /// The trigger of the dropped-results announcement (feature 517).
    public static let droppedTrigger: String = "reconciliation"

    /// The words for `count` saved results a restore could not check and removed (feature 517, clarification Q2):
    /// "n saved results could not be checked and were removed." ("1 saved result could not be checked and was
    /// removed." for one); empty for 0 or fewer.
    public static func droppedText(_ count: Int) -> String {
        if count <= 0 { return "" }
        if count == 1 { return "1 saved result could not be checked and was removed." }
        return "\(count) saved results could not be checked and were removed."
    }

    /// The plan of `count` dropped results (feature 517): kind `state` with ``droppedText(_:)``, no haptic, trigger
    /// ``droppedTrigger``; ``none`` for 0 or fewer.
    public static func dropped(count: Int) -> MyceliumArchitectFeedbackPlan {
        guard count > 0 else { return .none }
        return MyceliumArchitectFeedbackPlan(text: droppedText(count), kind: .state, haptic: nil,
                                             trigger: droppedTrigger)
    }

    /// The plan of a revealed hint (clarification Q1): kind `state` with the hint's words `text`, no haptic, trigger
    /// "hint".
    public static func hint(text: String) -> MyceliumArchitectFeedbackPlan {
        MyceliumArchitectFeedbackPlan(text: text, kind: .state, haptic: nil, trigger: hintTrigger)
    }

    /// The words of the panel's summary element (clarification Q4): "a actions left. <the progress in words>. Cursor:
    /// <the cursor cell in words>. Shown: pulse p of P. Level n, band b."
    ///
    /// The progress is ``progressWords(_:)`` capitalised; the cursor cell is the level's cell words of `cursor`
    /// ("(9, 4): nutrient value 36, empty, grown at pulse 7"; "(c, r): off the board" for a cell off the board); p is
    /// the core's shown pulse and P the report's pulses run; n and b the core's level number and `band`. "1 action
    /// left" for one. A pure function of the core and the cursor.
    public static func summaryText(core: MyceliumArchitectExperienceCore, cursor: MyceliumArchitectCell) -> String {
        let play: MyceliumArchitectPlay = core.play
        return capitalised(actionsLeftWords(play.actionsLeft)) + ". " + capitalised(progressWords(play))
            + ". Cursor: " + play.level.cellDescription(cursor, arrangement: play.arrangement, report: play.report)
            + ". Shown: pulse \(core.shownPulse) of \(play.report.pulsesRun). Level \(core.levelNumber), band "
            + "\(core.band)."
    }

    /// The name of a mode in a level announcement: "campaign", "practice", "daily" (feature 515) or "replay" (feature
    /// 517).
    public static func modeName(_ mode: MyceliumArchitectMode) -> String {
        switch mode {
        case .campaign: "campaign"
        case .practice: "practice"
        case .daily: "daily"
        case .replay: "replay"
        }
    }

    /// The terminals the play's report of the current arrangement reaches (`MyceliumArchitectReport.terminalsReached`),
    /// 0 … the level's terminals.
    public static func terminalsReached(_ play: MyceliumArchitectPlay) -> Int {
        var count: Int = 0
        for pulse in play.report.terminalPulses where pulse != nil { count += 1 }
        return count
    }

    /// The progress in words, without the actions: the level's own progress words
    /// (`MyceliumArchitectLevel.progressDescription(report:actionsLeft:)`) without their closing actions left, which
    /// the summary says first.
    public static func progressWords(_ play: MyceliumArchitectPlay) -> String {
        var words: String = play.level.progressDescription(report: play.report, actionsLeft: play.actionsLeft)
        let suffix: String = "; " + actionsLeftWords(play.actionsLeft)
        if words.hasSuffix(suffix) { words = String(words.dropLast(suffix.count)) }
        return words
    }

    /// The control of a player record kind ("cell.nutrient", "cell.blocker", "cell.clear", "root.seed",
    /// "root.unseed", "growth.run", "play.undo", "play.redo"); nil for an event record.
    public static func control(of kind: MyceliumArchitectRecord.Kind) -> String? {
        switch kind {
        case .nutrient: "cell.nutrient"
        case .blocker: "cell.blocker"
        case .clear: "cell.clear"
        case .seed: "root.seed"
        case .unseed: "root.unseed"
        case .run: "growth.run"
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

    /// The progress after an accepted action: "t of n terminals reached, running now would win, a actions left."
    /// ("… would fail" when the play's report fails).
    static func progress(_ play: MyceliumArchitectPlay) -> String {
        let verdict: String = play.report.wins ? "running now would win" : "running now would fail"
        return "\(terminalsReached(play)) of \(play.level.terminals.count) terminals reached, " + verdict + ", "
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

    /// Whether `play` recorded a nutrient, blocker, clear, seed or unseed action, a run, an undo or a redo.
    static func hasPlayerRecords(_ play: MyceliumArchitectPlay) -> Bool {
        for record in play.records where control(of: record.kind) != nil { return true }
        return false
    }

    /// The `level` plan of `core`: "Level n, band b, <mode>." from its level number, `band` and `mode`, and its
    /// tutorial instruction (with a full stop) while its `tutorial` is not done.
    static func levelPlan(_ core: MyceliumArchitectExperienceCore) -> MyceliumArchitectFeedbackPlan {
        var text: String = "Level \(core.levelNumber), band \(core.band), " + modeName(core.mode) + "."
        if core.tutorial != .done { text += " " + sentence(core.tutorial.text) }
        return MyceliumArchitectFeedbackPlan(text: text, kind: .level, haptic: nil, trigger: levelTrigger)
    }

    /// The `outcome` plan of `core`'s ended play: the win with its actions spent (and stars against its
    /// `certifiedActionCount` when its `mode` awards them: campaign and daily, never practice or replay — feature 517),
    /// haptic `success`; or its `failureExplanation`, haptic `warning`.
    static func outcomePlan(_ core: MyceliumArchitectExperienceCore,
                            trigger: String) -> MyceliumArchitectFeedbackPlan {
        let play: MyceliumArchitectPlay = core.play
        if play.stage == .won {
            let spent: Int = MyceliumArchitectProgress.actionsSpent(play)
            var text: String = wonText + " Level won spending " + actionsWords(spent)
            if core.mode.awardsStars {
                let stars: Int = MyceliumArchitectProgress.stars(actionsSpent: spent,
                                                                 certified: core.certifiedActionCount)
                text += ", \(stars) of 3 stars"
            }
            return MyceliumArchitectFeedbackPlan(text: text + ".", kind: .outcome, haptic: .success, trigger: trigger)
        }
        let text: String = core.failureExplanation?.text ?? MyceliumArchitectFailureExplanation.advice
        return MyceliumArchitectFeedbackPlan(text: text, kind: .outcome, haptic: .warning, trigger: trigger)
    }

    /// The first sentence of one accepted `record`: "Nutrient placed at (c, r).", "Blocker placed at (c, r).",
    /// "Cleared (c, r).", "Filament seeded to the <direction>.", "Filament to the <direction> removed.", "Undone." or
    /// "Redone."; empty for any other kind or a record without its action.
    static func changeWords(record: MyceliumArchitectRecord) -> String {
        switch record.kind {
        case .undo: return "Undone."
        case .redo: return "Redone."
        case .nutrient:
            guard case .nutrient(let cell)? = record.action else { return "" }
            return "Nutrient placed at " + cell.words + "."
        case .blocker:
            guard case .blocker(let cell)? = record.action else { return "" }
            return "Blocker placed at " + cell.words + "."
        case .clear:
            guard case .clear(let cell)? = record.action else { return "" }
            return "Cleared " + cell.words + "."
        case .seed:
            guard case .seed(let direction)? = record.action else { return "" }
            return "Filament seeded to the " + direction.words + "."
        case .unseed:
            guard case .unseed(let direction)? = record.action else { return "" }
            return "Filament to the " + direction.words + " removed."
        case .run, .begin, .dismissTutorial, .pause, .resume, .showResult: return ""
        }
    }

    /// The plan of the accepted player records `players` that took `old` to `new`.
    static func playPlan(old: MyceliumArchitectExperienceCore, new: MyceliumArchitectExperienceCore,
                         players: [MyceliumArchitectRecord]) -> MyceliumArchitectFeedbackPlan {
        let play: MyceliumArchitectPlay = new.play
        let trigger: String = players.last.flatMap { control(of: $0.kind) } ?? ""
        if play.stage != old.play.stage && (play.stage == .won || play.stage == .failed) {
            return outcomePlan(new, trigger: trigger)
        }
        let first: String = players.count == 1 ? changeWords(record: players[0]) : ""
        let text: String = first.isEmpty ? progress(play) : first + " " + progress(play)
        return MyceliumArchitectFeedbackPlan(text: text, kind: .state, haptic: .selection, trigger: trigger)
    }
}
