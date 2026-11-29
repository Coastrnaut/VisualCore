// CrystalQuarryFeedbackPlan — feature 536 (R02-G24-06) T-R02G2406-003 (FR-R02G2406-001, 002, 003, 008;
// SC-R02G2406-001, 002; clarifications Q1, Q2; research R1, R2; contracts/api.md; data-model.md). The VoiceOver
// announcement, the haptic and the trigger of one change of Crystal Quarry, as a pure function of the core before and
// after accepted actions (or of a refusal's reason code, or of a revealed hint's text), the rule that keeps an outcome
// from being talked over, and the words of the panel's summary element. The presenter only routes the plan through the
// shared feedback route (the person's haptics switch, the shared planners' rate limits); a plan never changes state.
// Modelled on feature 526's `ErosionPainterFeedbackPlan`.
//
// Words: cells and pieces as "(c, r)" (`CrystalQuarryCell.words`), planes by direction and number
// (`CrystalQuarryPlane.words`), amounts by `crystalQuarryNumber` (a true minus sign). The progress tail that follows
// every accepted split, take-back, lift, put-back, undo and redo is
// " t of n target gems exposed, energy e of E left, committing now would win, a actions left." ("… would fail" when the
// play's report fails; "1 action left" for one) — n the level's target nodes, t those among the new report's
// `exposedNodes` (as `CrystalQuarryLevel.progressDescription` counts them), e the report's energy left and E the
// level's energy.
//
// Mode, tutorial, stars and band come from feature 535's adapter state on the cores: `mode`, `tutorial`,
// `certifiedActionCount` and `band`.
//
// Classification of `after(old:new:)`, first match wins:
//   1. a level or mode change: the level number or `mode` differs, or the play was replaced by another one that is
//      not the old play plus one or more records (`level.next`, `level.select`, `mode.*` and a reset open a fresh
//      play) → `level`, "Level n, band b, <campaign|practice|daily>." plus " " and the tutorial instruction with a
//      full stop while the new core's `tutorial` is not done; no haptic; trigger "level";
//   2. accepted actions: the play gained records of which at least one is a player record other than a plane
//      selection or rotation (split, unsplit, lift, unlift, commit, undo or redo); the trigger is the control of the
//      last such record ("cell.split", "plan.unsplit", "cell.lift", "cell.unlift", "quarry.commit", "play.undo",
//      "play.redo"):
//        a new end (the stage became won or failed: a commit, or a redo that commits again) plans only its outcome:
//          won: `outcome`, "The slate parts and every target gem is exposed. Level won spending a actions, k of 3
//               stars." (practice: "… Level won spending a actions."; "1 action" for one), haptic `success`; a is
//               `CrystalQuarryProgress.actionsSpent(_:)` and k `CrystalQuarryProgress.stars(actionsSpent:certified:)`
//               against the new core's `certifiedActionCount`;
//          failed: `outcome`, feature 535's failure explanation (the new core's `failureExplanation?.text`, its
//               advice alone when there is none), haptic `warning`;
//        otherwise the last such record by its kind: "Split n: <plane words> across piece p, cost c of e energy left."
//        (the new report's last step, `CrystalQuarryLevel.stepDescription` capitalised), "Split n taken back." (n the
//        number of the split removed), "Lifted piece p.", "Put back piece p." (p the piece holding the cell in the new
//        report), "Undone.", "Redone."; followed by the progress tail; `state`, haptic `selection` (an undo out of a
//        failed play returns it to playing and is a `state`). Several records in one change (a stroke's select and
//        split) plan the last one;
//   3. the same untouched play (no player record) reopened with its tutorial shown again (the new core's `tutorial`
//      is the level's initial step, not done, and differs from the old core's) → the `level` plan of case 1;
//   4. otherwise (nothing changed, a plane selection or rotation alone, only event records added, the tutorial
//      dismissed) → ``CrystalQuarryFeedbackPlan/none``.
// The cursor, previews, inspections, the view and the Sound toggle are presentation only and plan nothing. A revealed
// hint is `hint(text:)`: `state` with the hint's words, no haptic, trigger "hint". A refusal is `refused(code:)`:
// `rejection`, haptic `error`, the trigger the bare code (``bareCode(_:)``: the engine's `action.rule.` prefix and the
// game's `r02-g24.` read off), one sentence (``refusalText(code:)``). An outcome is never talked over:
// ``speaks(_:at:lastOutcomeAt:)`` says a `state` or `rejection` routed within ``outcomeHold`` (0.5 s) of the last
// routed `outcome` is logged and felt but not spoken. Integers only; no clock, no randomness.
//
// Feature 537 (R02-G24-07) T-R02G2407-003 (FR-R02G2407-004; clarifications Q2, Q4): the replay refusals have their
// words ("There is no saved solution to replay for this level." for `r02-g24.no-replay`, "The replay is over." for
// `r02-g24.replay-end`, "Stop the replay first." for `r02-g24.replay`); a `replay.step` adds one record to the same
// play, so it is planned like the action it applies (case 2, the trigger that action's control; a replayed select
// alone plans nothing, as any plane selection), and `replay.start` and `replay.stop` open a fresh play (case 1, mode
// "replay" or "campaign"); a replayed win claims no stars (replay never awards them, `CrystalQuarryMode.awardsStars`);
// `modeName(.replay)` is "replay". The `settings.sound` choice is presentation for the plan and plans nothing.
import Foundation
import VisualCoreSimulation

/// The announcement (text and kind), the haptic and the trigger of one change of Crystal Quarry (feature 536,
/// clarification Q1). Texts are plain English with whole numbers, built from the cores alone so tests compare them
/// exactly.
public struct CrystalQuarryFeedbackPlan: Sendable, Equatable {
    /// The text VoiceOver speaks, or nil when nothing is announced.
    public let text: String?
    /// The announcement kind, or nil when nothing is announced.
    public let kind: AnnouncementKind?
    /// The haptic to play, or nil for none.
    public let haptic: HapticKind?
    /// What caused the plan, for the feedback log: the control ("cell.split", "play.undo", …), the bare refusal code
    /// ("budget", "stage", …), "hint" or "level"; empty for ``none``.
    public let trigger: String

    /// A plan of the given parts (not checked; the factory functions keep text and kind together).
    public init(text: String?, kind: AnnouncementKind?, haptic: HapticKind?, trigger: String) {
        self.text = text
        self.kind = kind
        self.haptic = haptic
        self.trigger = trigger
    }

    /// No announcement, no haptic and an empty trigger: nothing to say.
    public static let none = CrystalQuarryFeedbackPlan(text: nil, kind: nil, haptic: nil, trigger: "")

    /// The opening sentence of a win: "The slate parts and every target gem is exposed."
    public static let wonText: String = "The slate parts and every target gem is exposed."

    /// The sentence of a refusal whose code has no words of its own: "That action is not available now."
    public static let defaultRefusalText: String = "That action is not available now."

    /// The engine's prefix of a refusal that the core itself returned (`action.rule.<code>`).
    public static let rulePrefix: String = "action.rule."

    /// The game's prefix of its own reason codes (`r02-g24.<code>`), read off by ``bareCode(_:)``.
    public static let gamePrefix: String = "r02-g24."

    /// The trigger of a level or mode change.
    public static let levelTrigger: String = "level"

    /// The trigger of a revealed hint.
    public static let hintTrigger: String = "hint"

    /// The seconds after a routed `outcome` during which a `state` or `rejection` is logged and felt but not spoken
    /// (research R2).
    public static let outcomeHold: Double = 0.5

    /// The plan for the change from `old` to `new` (see the file header for the order of the cases and the exact
    /// texts): reads the cores' play, level number, `mode`, `tutorial`, `certifiedActionCount` and `band` (feature
    /// 535). Reads only.
    ///
    /// - Parameters:
    ///   - old: the core before the change.
    ///   - new: the core after it.
    public static func after(old: CrystalQuarryExperienceCore,
                             new: CrystalQuarryExperienceCore) -> CrystalQuarryFeedbackPlan {
        let oldRecords: [CrystalQuarryRecord] = old.play.records
        let newRecords: [CrystalQuarryRecord] = new.play.records
        let extended: Bool = old.play.level == new.play.level
            && newRecords.count > oldRecords.count
            && Array(newRecords.prefix(oldRecords.count)) == oldRecords
        let sameLevel: Bool = old.levelNumber == new.levelNumber && old.mode == new.mode
        if !sameLevel || (old.play != new.play && !extended) {
            return levelPlan(new)
        }
        if extended {
            let added: [CrystalQuarryRecord] = Array(newRecords.dropFirst(oldRecords.count))
            var last: CrystalQuarryRecord? = nil
            for record in added where control(of: record.kind) != nil && !isSilent(record.kind) { last = record }
            guard let record = last else { return .none }
            return playPlan(old: old, new: new, record: record)
        }
        if old.play == new.play && old.tutorial != new.tutorial
            && new.tutorial == CrystalQuarryTutorialStep.initial(level: new.levelNumber)
            && new.tutorial != .done && !hasPlayerRecords(new.play) {
            return levelPlan(new)
        }
        return .none
    }

    /// The plan of a refused action with reason code `code` (bare, "budget"; the game's, "r02-g24.budget"; or as the
    /// engine reports it, "action.rule.r02-g24.budget"): kind `rejection`, haptic `error`, text
    /// ``refusalText(code:)``, trigger ``bareCode(_:)``.
    public static func refused(code: String) -> CrystalQuarryFeedbackPlan {
        CrystalQuarryFeedbackPlan(text: refusalText(code: code), kind: .rejection, haptic: .error,
                                  trigger: bareCode(code))
    }

    /// `code` without the engine's ``rulePrefix`` and then without the game's ``gamePrefix``:
    /// "action.rule.r02-g24.budget" and "r02-g24.budget" read "budget"; a code with neither prefix is returned as it
    /// is.
    public static func bareCode(_ code: String) -> String {
        var bare: String = code
        if bare.hasPrefix(rulePrefix) { bare = String(bare.dropFirst(rulePrefix.count)) }
        if bare.hasPrefix(gamePrefix) { bare = String(bare.dropFirst(gamePrefix.count)) }
        return bare
    }

    /// The one sentence of a refusal with reason code `code`, also shown by the panel in place of its "That change was
    /// refused: …" line (clarification Q1, word for word; the code read through ``bareCode(_:)``): "The level is over:
    /// undo a failed commit or go to the next level." (`stage`), "That cannot be done here (off the lattice, bedrock,
    /// a lifted piece, a repeated split, an empty side, a piece not lifted, the plane already selected, one direction
    /// only), or there is nothing to take back, undo or redo." (`action`, the mirror's words capitalised with a full
    /// stop), "No actions are left: take back a split or a lift, or commit." (`budget`), "The play changed before the
    /// action arrived." (`stale`), "The next level could not be made." (`level`, `generation`), "That level is not
    /// open yet, or there is no next open level." (`locked`), "That date cannot be used." (`date`), "The values must
    /// be whole numbers." (`not-whole`), "This level has no plane of that number." (`plane`); since feature 537 "There
    /// is no saved solution to replay for this level." (`no-replay`), "The replay is over." (`replay-end`) and "Stop
    /// the replay first." (`replay`); any other code (the kernel's `newer-schema`, `malformed`, `witness`, the
    /// engine's own codes such as `action.out-of-range`) ``defaultRefusalText``.
    public static func refusalText(code: String) -> String {
        switch bareCode(code) {
        case "stage": return "The level is over: undo a failed commit or go to the next level."
        case "action":
            return "That cannot be done here (off the lattice, bedrock, a lifted piece, a repeated split, an empty "
                + "side, a piece not lifted, the plane already selected, one direction only), or there is nothing to "
                + "take back, undo or redo."
        case "budget": return "No actions are left: take back a split or a lift, or commit."
        case "stale": return "The play changed before the action arrived."
        case "level", "generation": return "The next level could not be made."
        case "locked": return "That level is not open yet, or there is no next open level."
        case "date": return "That date cannot be used."
        case "not-whole": return "The values must be whole numbers."
        case "plane": return "This level has no plane of that number."
        // Feature 537: the replay refusals.
        case "no-replay": return "There is no saved solution to replay for this level."
        case "replay-end": return "The replay is over."
        case "replay": return "Stop the replay first."
        default: return defaultRefusalText
        }
    }

    /// The plan of a revealed hint (clarification Q1): kind `state` with the hint's words `text`, no haptic, trigger
    /// "hint".
    public static func hint(text: String) -> CrystalQuarryFeedbackPlan {
        CrystalQuarryFeedbackPlan(text: text, kind: .state, haptic: nil, trigger: hintTrigger)
    }

    /// Whether a routed plan of `kind` at feedback time `time` is spoken (research R2): false for a `state` or a
    /// `rejection` less than ``outcomeHold`` after `lastOutcomeAt`, the time the last `outcome` was routed (such a plan
    /// is still logged and felt); true otherwise — for an `outcome` or a `level`, with no outcome routed yet
    /// (`lastOutcomeAt` nil), and from exactly ``outcomeHold`` after it.
    public static func speaks(_ kind: AnnouncementKind, at time: Double, lastOutcomeAt: Double?) -> Bool {
        guard kind == .state || kind == .rejection else { return true }
        guard let last = lastOutcomeAt else { return true }
        return time - last >= outcomeHold
    }

    /// The words of the panel's summary element (clarification Q2): "a actions left. <progress>. Committing now would
    /// win. Cursor: <cell>. Plane: plane i of P, <plane words>. Level n, band b." — or "Committing now would fail:
    /// <failure>." when the play's report fails.
    ///
    /// The progress is the level's progress words (`CrystalQuarryLevel.progressDescription(report:actionsLeft:)`)
    /// without their closing actions left, which the summary says first, capitalised; the failure is the level's
    /// failure words; the cell is the level's cell words of `cursor` ("(5, 3): chunk 4, piece (4, 2), target gem, …";
    /// "(c, r): off the lattice" off the lattice); the plane is ``planeValue(_:)``; n and b the core's level number and
    /// `band`. "1 action left" for one. A pure function of the core and the cursor.
    public static func summaryText(core: CrystalQuarryExperienceCore, cursor: CrystalQuarryCell) -> String {
        let play: CrystalQuarryPlay = core.play
        let level: CrystalQuarryLevel = play.level
        var verdict: String = "Committing now would win."
        if let failure = play.report.failure {
            verdict = "Committing now would fail: " + level.failureDescription(failure) + "."
        }
        return capitalised(actionsLeftWords(play.actionsLeft)) + ". " + capitalised(progressWords(play)) + ". "
            + verdict + " Cursor: " + level.cellDescription(cursor, plan: play.plan, report: play.report)
            + ". Plane: " + planeValue(play) + ". Level \(core.levelNumber), band \(core.band)."
    }

    /// The target nodes of the play's level exposed in the play's report of the current plan (`exposed`, among the
    /// report's `exposedNodes`) and the level's target nodes (`total`), counted as
    /// `CrystalQuarryLevel.progressDescription(report:actionsLeft:)` counts them.
    public static func targetsExposed(_ play: CrystalQuarryPlay) -> (exposed: Int, total: Int) {
        let nodes: [CrystalQuarryNode] = play.level.nodes
        let exposedNodes: [Int] = play.report.exposedNodes
        var exposed: Int = 0
        var total: Int = 0
        for index in 0..<nodes.count where nodes[index].kind == .target {
            total += 1
            if exposedNodes.contains(index) { exposed += 1 }
        }
        return (exposed, total)
    }

    /// The progress tail after an accepted player record, with its leading space:
    /// " t of n target gems exposed, energy e of E left, committing now would win, a actions left." ("… would fail"
    /// when the play's report fails; "1 action left" for one; e by `crystalQuarryNumber`).
    public static func progressTail(_ play: CrystalQuarryPlay) -> String {
        let targets: (exposed: Int, total: Int) = targetsExposed(play)
        let verdict: String = play.report.wins ? "committing now would win" : "committing now would fail"
        return " \(targets.exposed) of \(targets.total) target gems exposed, energy "
            + crystalQuarryNumber(play.report.energyLeft) + " of \(play.level.energy) left, " + verdict + ", "
            + actionsLeftWords(play.actionsLeft) + "."
    }

    /// The selected plane as the panel's plane element and the Plane and Rotate buttons read it (clarification Q2):
    /// "plane i of P, <plane words>" — i its 1-based place in the level's planes, P their count ("plane 2 of 5,
    /// vertical plane 3").
    public static func planeValue(_ play: CrystalQuarryPlay) -> String {
        let planes: [CrystalQuarryPlane] = play.level.planes
        var place: Int = 0
        for index in 0..<planes.count where planes[index] == play.selected {
            place = index + 1
            break
        }
        return "plane \(place) of \(planes.count), " + play.selected.words
    }

    /// The name of a mode in a level announcement: "campaign", "practice" or "daily" (feature 535); "replay" (feature
    /// 537).
    public static func modeName(_ mode: CrystalQuarryMode) -> String {
        switch mode {
        case .campaign: "campaign"
        case .practice: "practice"
        case .daily: "daily"
        case .replay: "replay"
        }
    }

    /// The control of a player record kind ("plane.select", "plane.rotate", "cell.split", "plan.unsplit", "cell.lift",
    /// "cell.unlift", "quarry.commit", "play.undo", "play.redo"); nil for an event record.
    public static func control(of kind: CrystalQuarryRecord.Kind) -> String? {
        switch kind {
        case .select: "plane.select"
        case .rotate: "plane.rotate"
        case .split: "cell.split"
        case .unsplit: "plan.unsplit"
        case .lift: "cell.lift"
        case .unlift: "cell.unlift"
        case .commit: "quarry.commit"
        case .undo: "play.undo"
        case .redo: "play.redo"
        case .begin, .dismissTutorial, .pause, .resume, .showResult: nil
        }
    }

    /// Whether a player record of `kind` plans nothing on its own: a plane selection or rotation (clarification Q1,
    /// open choice 1: it spends nothing and changes no rock).
    static func isSilent(_ kind: CrystalQuarryRecord.Kind) -> Bool {
        kind == .select || kind == .rotate
    }

    /// "a actions left" ("1 action left" for one).
    static func actionsLeftWords(_ count: Int) -> String {
        count == 1 ? "1 action left" : "\(count) actions left"
    }

    /// "a actions" ("1 action" for one).
    static func actionsWords(_ count: Int) -> String {
        count == 1 ? "1 action" : "\(count) actions"
    }

    /// The level's progress words of the play's report (`CrystalQuarryLevel.progressDescription(report:actionsLeft:)`)
    /// without their closing "; a actions left".
    static func progressWords(_ play: CrystalQuarryPlay) -> String {
        let words: String = play.level.progressDescription(report: play.report, actionsLeft: play.actionsLeft)
        let suffix: String = "; " + actionsLeftWords(play.actionsLeft)
        return words.hasSuffix(suffix) ? String(words.dropLast(suffix.count)) : words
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

    /// Whether `play` recorded a player action (a select, rotate, split, unsplit, lift, unlift, commit, undo or redo).
    static func hasPlayerRecords(_ play: CrystalQuarryPlay) -> Bool {
        for record in play.records where control(of: record.kind) != nil { return true }
        return false
    }

    /// The `level` plan of `core`: "Level n, band b, <mode>." from its level number, `band` and `mode`, and its
    /// tutorial instruction (with a full stop) while its `tutorial` is not done.
    static func levelPlan(_ core: CrystalQuarryExperienceCore) -> CrystalQuarryFeedbackPlan {
        var text: String = "Level \(core.levelNumber), band \(core.band), " + modeName(core.mode) + "."
        if core.tutorial != .done { text += " " + sentence(core.tutorial.text) }
        return CrystalQuarryFeedbackPlan(text: text, kind: .level, haptic: nil, trigger: levelTrigger)
    }

    /// The `outcome` plan of `core`'s ended play: the win with its actions spent (and stars against its
    /// `certifiedActionCount` when its `mode` awards them: campaign and daily, never practice or replay — feature 537),
    /// haptic `success`; or its `failureExplanation`, haptic `warning`.
    static func outcomePlan(_ core: CrystalQuarryExperienceCore, trigger: String) -> CrystalQuarryFeedbackPlan {
        let play: CrystalQuarryPlay = core.play
        if play.stage == .won {
            let spent: Int = CrystalQuarryProgress.actionsSpent(play)
            var text: String = wonText + " Level won spending " + actionsWords(spent)
            if core.mode.awardsStars {
                let stars: Int = CrystalQuarryProgress.stars(actionsSpent: spent, certified: core.certifiedActionCount)
                text += ", \(stars) of 3 stars"
            }
            return CrystalQuarryFeedbackPlan(text: text + ".", kind: .outcome, haptic: .success, trigger: trigger)
        }
        let text: String = core.failureExplanation?.text ?? CrystalQuarryFailureExplanation.advice
        return CrystalQuarryFeedbackPlan(text: text, kind: .outcome, haptic: .warning, trigger: trigger)
    }

    /// The piece holding `cell` in `play`'s report in words, or the cell's words when it is off the lattice.
    static func pieceWords(_ cell: CrystalQuarryCell, play: CrystalQuarryPlay) -> String {
        guard play.level.contains(cell) else { return cell.words }
        return play.report.pieces[cell.row][cell.column].words
    }

    /// The first sentence of the accepted `record` on the new `play`: "Split n: <plane words> across piece p, cost c of
    /// e energy left." (the report's last step), "Split n taken back.", "Lifted piece p.", "Put back piece p.",
    /// "Undone." or "Redone."; empty for any other kind or a record without its action.
    static func changeWords(record: CrystalQuarryRecord, play: CrystalQuarryPlay) -> String {
        switch record.kind {
        case .undo: return "Undone."
        case .redo: return "Redone."
        case .split:
            guard let step = play.report.steps.last else { return "" }
            return capitalised(play.level.stepDescription(step)) + "."
        case .unsplit:
            return "Split \(play.plan.splits.count + 1) taken back."
        case .lift:
            guard case .lift(let cell)? = record.action else { return "" }
            return "Lifted piece " + pieceWords(cell, play: play) + "."
        case .unlift:
            guard case .unlift(let cell)? = record.action else { return "" }
            return "Put back piece " + pieceWords(cell, play: play) + "."
        case .select, .rotate, .commit, .begin, .dismissTutorial, .pause, .resume, .showResult: return ""
        }
    }

    /// The plan of the accepted player `record` (the last one that is not a selection or rotation) that, with any
    /// records before it, took `old` to `new`.
    static func playPlan(old: CrystalQuarryExperienceCore, new: CrystalQuarryExperienceCore,
                         record: CrystalQuarryRecord) -> CrystalQuarryFeedbackPlan {
        let play: CrystalQuarryPlay = new.play
        let trigger: String = control(of: record.kind) ?? ""
        if play.stage != old.play.stage && (play.stage == .won || play.stage == .failed) {
            return outcomePlan(new, trigger: trigger)
        }
        let first: String = changeWords(record: record, play: play)
        let tail: String = progressTail(play)
        let text: String = first.isEmpty ? String(tail.dropFirst()) : first + tail
        return CrystalQuarryFeedbackPlan(text: text, kind: .state, haptic: .selection, trigger: trigger)
    }
}

/// One entry of the presenter's feedback log (feature 536, clarification Q1): the kind, text, haptic and trigger of a
/// routed plan, with VoiceOver on or off. Kept on the device only; never saved or sent.
public struct CrystalQuarryFeedbackEntry: Sendable, Equatable {
    /// The announcement kind, or nil when nothing was announced.
    public let kind: AnnouncementKind?
    /// The announcement text, or nil when nothing was announced.
    public let text: String?
    /// The haptic, or nil for none.
    public let haptic: HapticKind?
    /// The trigger: the control, the bare refusal code, "hint" or "level".
    public let trigger: String

    /// The entry of a routed `plan`.
    public init(_ plan: CrystalQuarryFeedbackPlan) {
        kind = plan.kind
        text = plan.text
        haptic = plan.haptic
        trigger = plan.trigger
    }
}
