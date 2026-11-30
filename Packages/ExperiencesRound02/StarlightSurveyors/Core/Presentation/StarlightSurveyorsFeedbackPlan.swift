// StarlightSurveyorsFeedbackPlan — feature 546 (R02-G25-06) T-R02G2506-003 (FR-R02G2506-001, 002, 003, 008;
// SC-R02G2506-001, 002; clarifications Q1, Q2; research R1 … R4; contracts/api.md; data-model.md). The VoiceOver
// announcement, the haptic and the trigger of one change of Starlight Surveyors, as a pure function of the core before
// and after accepted actions (or of a refusal's reason code, or of a revealed hint's text), the rule that keeps an
// outcome from being talked over, the values of the panel's adjustable and button elements and the words of its summary
// element. The presenter only routes the plan through the shared feedback route (the person's haptics switch, the
// shared planners' rate limits); a plan never changes state. Modelled on feature 536's `CrystalQuarryFeedbackPlan`.
//
// Words: gimbals as "gimbal y" (`StarlightSurveyorsAxis.words`), angles in degrees with a true minus sign
// (`StarlightSurveyorsPose.degrees`, "−15°"), zooms as factors (`StarlightSurveyorsPose.zoomWords`, "2.5×"), poses as
// `StarlightSurveyorsPose.words` ("x 30°, y −15°, z 0°, zoom 2.5×"); stars, lenses and checkpoints by number from 1.
// The progress tail that follows every accepted turn, zoom, lock, unlock, undo and redo is
// " i of n required stars inside their lenses at checkpoint k[, bright star s glaring through lens l …], c of K
// checkpoints locked, committing now would win, a actions left." ("… would fail" when the play's report fails; "1
// action left" for one) — i the report preview's pairs that are `projected`, `insideViewport` and `insideLens`, n its
// pairs, k the next checkpoint from 1, one glare clause per preview glare entry, c the locks and K the checkpoints;
// with no checkpoint next (`report.preview` nil) " every checkpoint locked, committing now would …, a actions left.".
//
// Mode, tutorial, stars and band come from feature 545's adapter state on the cores: `mode`, `tutorial`,
// `certifiedActionCount` and `band`.
//
// Classification of `after(old:new:)`, first match wins:
//   1. a level or mode change: the level number or `mode` differs, or the play was replaced by another one that is
//      not the old play plus one or more records (`level.next`, `level.select`, `mode.*` and a reset open a fresh
//      play) → `level`, "Level n, band b, <campaign|practice|daily>." plus " " and the tutorial instruction with a
//      full stop while the new core's `tutorial` is not done; no haptic; trigger "level";
//   2. accepted actions: the play gained records of which at least one is a player record (turn, zoom, lock, unlock,
//      commit, undo or redo); the trigger is the control of the last such record ("gimbal.turn", "zoom.step",
//      "checkpoint.lock", "checkpoint.unlock", "alignment.commit", "play.undo", "play.redo"):
//        a new end (the stage became won or failed: a commit, or a redo that commits again) plans only its outcome:
//          won: `outcome`, "Every required star sits inside its lens and the constellations crystallize. Level won
//               spending a turns and zooms, k of 3 stars." (practice: "… Level won spending a turns and zooms."; "1
//               turn or zoom" for one), haptic `success`; a is `StarlightSurveyorsProgress.actionsSpent(_:)` and k
//               `StarlightSurveyorsProgress.stars(actionsSpent:certified:)` against the new core's
//               `certifiedActionCount`;
//          failed: `outcome`, feature 545's failure explanation (the new core's `failureExplanation?.text`, its
//               advice alone when there is none), haptic `warning`;
//        otherwise the last such record by its kind: "Gimbal y turned to −15°." (the new angle), "Zoomed in to 2.5×,
//        setting 3 of 4." or "Zoomed out to 2×, setting 2 of 4." (the new zoom and its place in the level's list),
//        "Checkpoint k locked at <pose words>." (the locked pose), "Checkpoint k unlocked.", "Undone.", "Redone.";
//        followed by the progress tail; `state`, haptic `selection` (an undo out of a failed play returns it to
//        playing and is a `state`). Several records in one change plan the last one;
//   3. the same untouched play (no player record) reopened with its tutorial shown again (the new core's `tutorial`
//      is the level's initial step, not done, and differs from the old core's) → the `level` plan of case 1;
//   4. otherwise (nothing changed, only event records added, the tutorial dismissed) →
//      ``StarlightSurveyorsFeedbackPlan/none``.
// Previews, the grabbed ring, inspections, the view orbit and its reset and the Sound toggle are presentation only and
// plan nothing. A revealed hint is `hint(text:)`: `state` with the hint's words, no haptic, trigger "hint". A refusal
// is `refused(code:)`: `rejection`, haptic `error`, the trigger the bare code (``bareCode(_:)``: the engine's
// `action.rule.` prefix and the game's `r02-g25.` read off), one sentence (``refusalText(code:)``). An outcome is never
// talked over: ``speaks(_:at:lastOutcomeAt:)`` says a `state` or `rejection` routed within ``outcomeHold`` (0.5 s) of
// the last routed `outcome` is logged and felt but not spoken. Integers only; no clock (times are passed in as
// `Double`), no randomness.
//
// Feature 547 (R02-G25-07) T-R02G2507-003 (FR-R02G2507-004, 006; clarifications Q2, Q4; research R14): the replay
// refusals have their words ("There is no saved solution to replay for this level." for `r02-g25.no-replay`, "The
// replay is over." for `r02-g25.replay-end`, "Stop the replay first." for `r02-g25.replay`); a `replay.step` adds one
// record to the same play, so it is planned like the action it applies (case 2, the trigger that action's control),
// and `replay.start` and `replay.stop` open a fresh play (case 1, "Level n, band b, replay." or "… campaign."); a
// replayed win claims no stars (replay never awards them, `StarlightSurveyorsMode.awardsStars`); `modeName(.replay)`
// is "replay". The `settings.sound` choice is presentation for the plan and plans nothing.
import Foundation
import VisualCoreSimulation

/// The announcement (text and kind), the haptic and the trigger of one change of Starlight Surveyors (feature 546,
/// clarification Q1). Texts are plain English with whole numbers, built from the cores alone so tests compare them
/// exactly.
public struct StarlightSurveyorsFeedbackPlan: Sendable, Equatable {
    /// The text VoiceOver speaks, or nil when nothing is announced.
    public let text: String?
    /// The announcement kind, or nil when nothing is announced.
    public let kind: AnnouncementKind?
    /// The haptic to play, or nil for none.
    public let haptic: HapticKind?
    /// What caused the plan, for the feedback log: the control ("gimbal.turn", "play.undo", …), the bare refusal code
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
    public static let none = StarlightSurveyorsFeedbackPlan(text: nil, kind: nil, haptic: nil, trigger: "")

    /// The opening sentence of a win: "Every required star sits inside its lens and the constellations crystallize."
    public static let wonText: String = "Every required star sits inside its lens and the constellations crystallize."

    /// The engine's prefix of a refusal that the core itself returned (`action.rule.<code>`).
    public static let rulePrefix: String = "action.rule."

    /// The game's prefix of its own reason codes (`r02-g25.<code>`), read off by ``bareCode(_:)``.
    public static let gamePrefix: String = "r02-g25."

    /// The sentence of a refusal whose code has no words of its own: "That action is not available now."
    public static let defaultRefusalText: String = "That action is not available now."

    /// The trigger of a level or mode change.
    public static let levelTrigger: String = "level"

    /// The trigger of a revealed hint.
    public static let hintTrigger: String = "hint"

    /// The seconds after a routed `outcome` during which a `state` or `rejection` is logged and felt but not spoken
    /// (research R3).
    public static let outcomeHold: Double = 0.5

    /// The plan for the change from `old` to `new` (see the file header for the order of the cases and the exact
    /// texts): reads the cores' play, level number, `mode`, `tutorial`, `certifiedActionCount` and `band` (feature
    /// 545). Reads only.
    ///
    /// - Parameters:
    ///   - old: the core before the change.
    ///   - new: the core after it.
    public static func after(old: StarlightSurveyorsExperienceCore,
                             new: StarlightSurveyorsExperienceCore) -> StarlightSurveyorsFeedbackPlan {
        let oldRecords: [StarlightSurveyorsRecord] = old.play.records
        let newRecords: [StarlightSurveyorsRecord] = new.play.records
        let extended: Bool = old.play.level == new.play.level
            && newRecords.count > oldRecords.count
            && Array(newRecords.prefix(oldRecords.count)) == oldRecords
        let sameLevel: Bool = old.levelNumber == new.levelNumber && old.mode == new.mode
        if !sameLevel || (old.play != new.play && !extended) {
            return levelPlan(new)
        }
        if extended {
            let added: [StarlightSurveyorsRecord] = Array(newRecords.dropFirst(oldRecords.count))
            var last: StarlightSurveyorsRecord? = nil
            for record in added where control(of: record.kind) != nil { last = record }
            guard let record = last else { return .none }
            return playPlan(old: old, new: new, record: record)
        }
        if old.play == new.play && old.tutorial != new.tutorial
            && new.tutorial == StarlightSurveyorsTutorialStep.initial(level: new.levelNumber)
            && new.tutorial != .done && !hasPlayerRecords(new.play) {
            return levelPlan(new)
        }
        return .none
    }

    /// The plan of a refused action with reason code `code` (bare, "budget"; the game's, "r02-g25.budget"; or as the
    /// engine reports it, "action.rule.r02-g25.budget"): kind `rejection`, haptic `error`, text
    /// ``refusalText(code:)``, trigger ``bareCode(_:)``.
    public static func refused(code: String) -> StarlightSurveyorsFeedbackPlan {
        StarlightSurveyorsFeedbackPlan(text: refusalText(code: code), kind: .rejection, haptic: .error,
                                       trigger: bareCode(code))
    }

    /// `code` without the engine's ``rulePrefix`` and then without the game's ``gamePrefix``:
    /// "action.rule.r02-g25.budget" and "r02-g25.budget" read "budget"; a code with neither prefix is returned as it
    /// is.
    public static func bareCode(_ code: String) -> String {
        var bare: String = code
        if bare.hasPrefix(rulePrefix) { bare = String(bare.dropFirst(rulePrefix.count)) }
        if bare.hasPrefix(gamePrefix) { bare = String(bare.dropFirst(gamePrefix.count)) }
        return bare
    }

    /// The one sentence of a refusal with reason code `code`, also shown by the panel in place of its "That change was
    /// refused: …" line (clarification Q1, word for word; the code read through ``bareCode(_:)``): "The level is over:
    /// undo a failed commit or go to the next level." (`stage`), "That cannot be done here (a fixed gimbal, gimbal y at
    /// its limit, no wider or narrower zoom, every checkpoint already locked, none locked), or there is nothing to undo
    /// or redo." (`action`), "No actions are left: undo a turn or a zoom, or lock, unlock or commit, which spend
    /// nothing." (`budget`), "The play changed before the action arrived." (`stale`), "The next level could not be
    /// made." (`level`, `generation`), "That level is not open yet, or there is no next open level." (`locked`), "That
    /// date does not exist." (`date`), "The values must be whole numbers." (`not-whole`), "A turn or a zoom needs a
    /// step of one up or one down." (`step`); since feature 547 "There is no saved solution to replay for this level."
    /// (`no-replay`), "The replay is over." (`replay-end`) and "Stop the replay first." (`replay`); any other code (the
    /// kernel's `newer-schema`, `malformed`, `witness`, the engine's own codes such as `action.out-of-range`)
    /// ``defaultRefusalText``.
    public static func refusalText(code: String) -> String {
        switch bareCode(code) {
        case "stage": return "The level is over: undo a failed commit or go to the next level."
        case "action":
            return "That cannot be done here (a fixed gimbal, gimbal y at its limit, no wider or narrower zoom, every "
                + "checkpoint already locked, none locked), or there is nothing to undo or redo."
        case "budget":
            return "No actions are left: undo a turn or a zoom, or lock, unlock or commit, which spend nothing."
        case "stale": return "The play changed before the action arrived."
        case "level", "generation": return "The next level could not be made."
        case "locked": return "That level is not open yet, or there is no next open level."
        case "date": return "That date does not exist."
        case "not-whole": return "The values must be whole numbers."
        case "step": return "A turn or a zoom needs a step of one up or one down."
        // Feature 547: the replay refusals.
        case "no-replay": return "There is no saved solution to replay for this level."
        case "replay-end": return "The replay is over."
        case "replay": return "Stop the replay first."
        default: return defaultRefusalText
        }
    }

    /// The plan of a revealed hint (clarification Q1): kind `state` with the hint's words `text`, no haptic, trigger
    /// "hint".
    public static func hint(text: String) -> StarlightSurveyorsFeedbackPlan {
        StarlightSurveyorsFeedbackPlan(text: text, kind: .state, haptic: nil, trigger: hintTrigger)
    }

    /// Whether a routed plan of `kind` at feedback time `time` is spoken (research R3): false for a `state` or a
    /// `rejection` less than ``outcomeHold`` after `lastOutcomeAt`, the time the last `outcome` was routed (such a plan
    /// is still logged and felt); true otherwise — for an `outcome` or a `level`, with no outcome routed yet
    /// (`lastOutcomeAt` nil), and from exactly ``outcomeHold`` after it.
    public static func speaks(_ kind: AnnouncementKind, at time: Double, lastOutcomeAt: Double?) -> Bool {
        guard kind == .state || kind == .rejection else { return true }
        guard let last = lastOutcomeAt else { return true }
        return time - last >= outcomeHold
    }

    /// The words of the panel's summary element (clarification Q2): "a actions left. <Progress>. Committing now would
    /// win. Checkpoint k: i of n required stars inside their lenses. Level n, band b." — "Committing now would fail:
    /// <failure>." when the play's report fails; "Bright star s glares through lens l." after the checkpoint sentence
    /// for each glare entry of the preview; "Every checkpoint is locked." in place of the checkpoint sentence with no
    /// checkpoint next.
    ///
    /// The progress is the level's progress words (`StarlightSurveyorsLevel.progressDescription(pose:report:
    /// actionsLeft:)`) without their closing actions left, which the summary says first, capitalised; the failure is
    /// the level's failure words; n and b the core's level number and `band`. "1 action left" for one. A pure function
    /// of the core.
    public static func summaryText(core: StarlightSurveyorsExperienceCore) -> String {
        let play: StarlightSurveyorsPlay = core.play
        var verdict: String = "Committing now would win."
        if let failure = play.report.failure {
            verdict = "Committing now would fail: " + play.level.failureDescription(failure) + "."
        }
        var checkpoint: String = "Every checkpoint is locked."
        if let stars = starsInside(play), let preview = play.report.preview {
            checkpoint = "Checkpoint \(stars.checkpoint): \(stars.inside) of \(stars.total) required stars inside "
                + "their lenses."
            for glare in preview.glare {
                checkpoint += " Bright star \(glare.star + 1) glares through lens \(glare.lens + 1)."
            }
        }
        return capitalised(actionsLeftWords(play.actionsLeft)) + ". " + capitalised(progressWords(play)) + ". "
            + verdict + " " + checkpoint + " Level \(core.levelNumber), band \(core.band)."
    }

    /// The next checkpoint's required stars inside their lenses at the current pose: `inside` the report preview's
    /// pairs that are `projected` (beyond the near depth), `insideViewport` and `insideLens`, `total` its pairs and
    /// `checkpoint` its number from 1; nil with every checkpoint locked (no preview).
    public static func starsInside(_ play: StarlightSurveyorsPlay) -> (inside: Int, total: Int, checkpoint: Int)? {
        guard let preview = play.report.preview else { return nil }
        var inside: Int = 0
        for pair in preview.pairs where pair.projected && pair.insideViewport && pair.insideLens { inside += 1 }
        return (inside, preview.pairs.count, preview.checkpoint + 1)
    }

    /// The progress tail after an accepted player record, with its leading space (data model):
    /// " i of n required stars inside their lenses at checkpoint k[, bright star s glaring through lens l …], c of K
    /// checkpoints locked, committing now would win, a actions left." ("… would fail" when the play's report fails;
    /// "1 action left" for one); with no checkpoint next " every checkpoint locked, committing now would …, a actions
    /// left.".
    public static func progressTail(_ play: StarlightSurveyorsPlay) -> String {
        let verdict: String = play.report.wins ? "committing now would win" : "committing now would fail"
        var head: String = " every checkpoint locked"
        if let stars = starsInside(play), let preview = play.report.preview {
            head = " \(stars.inside) of \(stars.total) required stars inside their lenses at checkpoint "
                + "\(stars.checkpoint)"
            for glare in preview.glare {
                head += ", bright star \(glare.star + 1) glaring through lens \(glare.lens + 1)"
            }
            head += ", \(play.locks.count) of \(play.level.checkpoints.count) checkpoints locked"
        }
        return head + ", " + verdict + ", " + actionsLeftWords(play.actionsLeft) + "."
    }

    /// The value of the adjustable element of `axis` and of its Turn buttons (clarification Q2): the gimbal's angle in
    /// degrees with a true minus sign, "−15°".
    public static func gimbalValue(_ axis: StarlightSurveyorsAxis, play: StarlightSurveyorsPlay) -> String {
        StarlightSurveyorsPose.degrees(play.pose.angle(axis))
    }

    /// The value of the zoom's adjustable element and of the Zoom buttons (clarification Q2): "2.5×, setting 3 of 4" —
    /// the zoom as a factor and its 1-based place in the level's list.
    public static func zoomValue(_ play: StarlightSurveyorsPlay) -> String {
        StarlightSurveyorsPose.zoomWords(play.pose.zoom) + ", " + settingWords(play)
    }

    /// The value of the Lock button (clarification Q2): "c of K checkpoints locked, checkpoint k would pass" (or
    /// "would not pass", by `StarlightSurveyorsSolver.passes(_:checkpoint:pose:)` of the next checkpoint at the pose),
    /// or "every checkpoint locked".
    public static func lockValue(_ play: StarlightSurveyorsPlay) -> String {
        let locked: Int = play.locks.count
        guard locked < play.level.checkpoints.count else { return "every checkpoint locked" }
        let passes: Bool = StarlightSurveyorsSolver.passes(play.level, checkpoint: locked, pose: play.pose)
        return unlockValue(play) + ", checkpoint \(locked + 1) " + (passes ? "would pass" : "would not pass")
    }

    /// The value of the Unlock button (clarification Q2): "c of K checkpoints locked".
    public static func unlockValue(_ play: StarlightSurveyorsPlay) -> String {
        "\(play.locks.count) of \(play.level.checkpoints.count) checkpoints locked"
    }

    /// The value of the Commit button (clarification Q2): "would win", or "would fail: <failure words>" when the
    /// play's report fails.
    public static func commitValue(_ play: StarlightSurveyorsPlay) -> String {
        guard let failure = play.report.failure else { return "would win" }
        return "would fail: " + play.level.failureDescription(failure)
    }

    /// The value of the Undo and Redo buttons (clarification Q2): "available" or "not available".
    public static func availability(_ available: Bool) -> String {
        available ? "available" : "not available"
    }

    /// The name of a mode in a level announcement: "campaign", "practice" or "daily" (feature 545); "replay" (feature
    /// 547).
    public static func modeName(_ mode: StarlightSurveyorsMode) -> String {
        switch mode {
        case .campaign: "campaign"
        case .practice: "practice"
        case .daily: "daily"
        case .replay: "replay"
        }
    }

    /// The control of a player record kind ("gimbal.turn", "zoom.step", "checkpoint.lock", "checkpoint.unlock",
    /// "alignment.commit", "play.undo", "play.redo"); nil for an event record.
    public static func control(of kind: StarlightSurveyorsRecord.Kind) -> String? {
        switch kind {
        case .turn: "gimbal.turn"
        case .zoom: "zoom.step"
        case .lock: "checkpoint.lock"
        case .unlock: "checkpoint.unlock"
        case .commit: "alignment.commit"
        case .undo: "play.undo"
        case .redo: "play.redo"
        case .begin, .dismissTutorial, .pause, .resume, .showResult: nil
        }
    }

    /// "setting i of n": the zoom's 1-based place in the level's list and the list's length (0 when the zoom is not
    /// listed, which the play never allows).
    static func settingWords(_ play: StarlightSurveyorsPlay) -> String {
        let zooms: [Int] = play.level.zooms
        var place: Int = 0
        for index in 0..<zooms.count where zooms[index] == play.pose.zoom {
            place = index + 1
            break
        }
        return "setting \(place) of \(zooms.count)"
    }

    /// "a actions left" ("1 action left" for one).
    static func actionsLeftWords(_ count: Int) -> String {
        count == 1 ? "1 action left" : "\(count) actions left"
    }

    /// "a turns and zooms" ("1 turn or zoom" for one).
    static func spentWords(_ count: Int) -> String {
        count == 1 ? "1 turn or zoom" : "\(count) turns and zooms"
    }

    /// The level's progress words of the play (`StarlightSurveyorsLevel.progressDescription(pose:report:actionsLeft:)`)
    /// without their closing "; actions left a of B".
    static func progressWords(_ play: StarlightSurveyorsPlay) -> String {
        let words: String = play.level.progressDescription(pose: play.pose, report: play.report,
                                                           actionsLeft: play.actionsLeft)
        let suffix: String = "; actions left " + starlightSurveyorsNumber(play.actionsLeft) + " of \(play.level.budget)"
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

    /// Whether `play` recorded a player action (a turn, zoom, lock, unlock, commit, undo or redo).
    static func hasPlayerRecords(_ play: StarlightSurveyorsPlay) -> Bool {
        for record in play.records where control(of: record.kind) != nil { return true }
        return false
    }

    /// The `level` plan of `core`: "Level n, band b, <mode>." from its level number, `band` and `mode`, and its
    /// tutorial instruction (with a full stop) while its `tutorial` is not done.
    static func levelPlan(_ core: StarlightSurveyorsExperienceCore) -> StarlightSurveyorsFeedbackPlan {
        var text: String = "Level \(core.levelNumber), band \(core.band), " + modeName(core.mode) + "."
        if core.tutorial != .done { text += " " + sentence(core.tutorial.text) }
        return StarlightSurveyorsFeedbackPlan(text: text, kind: .level, haptic: nil, trigger: levelTrigger)
    }

    /// The `outcome` plan of `core`'s ended play: the win with its turns and zooms spent (and stars against its
    /// `certifiedActionCount` when its `mode` awards them: campaign and daily, never practice or replay — feature
    /// 547), haptic `success`; or its `failureExplanation`, haptic `warning`.
    static func outcomePlan(_ core: StarlightSurveyorsExperienceCore,
                            trigger: String) -> StarlightSurveyorsFeedbackPlan {
        let play: StarlightSurveyorsPlay = core.play
        if play.stage == .won {
            let spent: Int = StarlightSurveyorsProgress.actionsSpent(play)
            var text: String = wonText + " Level won spending " + spentWords(spent)
            if core.mode.awardsStars {
                let stars: Int = StarlightSurveyorsProgress.stars(actionsSpent: spent,
                                                                  certified: core.certifiedActionCount)
                text += ", \(stars) of 3 stars"
            }
            return StarlightSurveyorsFeedbackPlan(text: text + ".", kind: .outcome, haptic: .success,
                                                  trigger: trigger)
        }
        let text: String = core.failureExplanation?.text ?? StarlightSurveyorsFailureExplanation.advice
        return StarlightSurveyorsFeedbackPlan(text: text, kind: .outcome, haptic: .warning, trigger: trigger)
    }

    /// The first sentence of the accepted `record` on the new `play`: "Gimbal y turned to −15°.", "Zoomed in to 2.5×,
    /// setting 3 of 4.", "Zoomed out to 2×, setting 2 of 4.", "Checkpoint k locked at <pose words>.", "Checkpoint k
    /// unlocked.", "Undone." or "Redone."; empty for any other kind or a record without its action.
    static func changeWords(record: StarlightSurveyorsRecord, play: StarlightSurveyorsPlay) -> String {
        switch record.kind {
        case .undo: return "Undone."
        case .redo: return "Redone."
        case .turn:
            guard case .turn(let axis, _)? = record.action else { return "" }
            return capitalised(axis.words) + " turned to " + StarlightSurveyorsPose.degrees(play.pose.angle(axis)) + "."
        case .zoom:
            guard case .zoom(let step)? = record.action else { return "" }
            let direction: String = step == .up ? "Zoomed in to " : "Zoomed out to "
            return direction + StarlightSurveyorsPose.zoomWords(play.pose.zoom) + ", " + settingWords(play) + "."
        case .lock:
            guard let locked = play.locks.last else { return "" }
            return "Checkpoint \(play.locks.count) locked at " + locked.words + "."
        case .unlock:
            return "Checkpoint \(play.locks.count + 1) unlocked."
        case .commit, .begin, .dismissTutorial, .pause, .resume, .showResult: return ""
        }
    }

    /// The plan of the accepted player `record` (the last one) that, with any records before it, took `old` to `new`.
    static func playPlan(old: StarlightSurveyorsExperienceCore, new: StarlightSurveyorsExperienceCore,
                         record: StarlightSurveyorsRecord) -> StarlightSurveyorsFeedbackPlan {
        let play: StarlightSurveyorsPlay = new.play
        let trigger: String = control(of: record.kind) ?? ""
        if play.stage != old.play.stage && (play.stage == .won || play.stage == .failed) {
            return outcomePlan(new, trigger: trigger)
        }
        let first: String = changeWords(record: record, play: play)
        let tail: String = progressTail(play)
        let text: String = first.isEmpty ? String(tail.dropFirst()) : first + tail
        return StarlightSurveyorsFeedbackPlan(text: text, kind: .state, haptic: .selection, trigger: trigger)
    }
}

/// One entry of the presenter's feedback log (feature 546, clarification Q1): the kind, text, haptic and trigger of a
/// routed plan, with VoiceOver on or off. Kept on the device only; never saved or sent.
public struct StarlightSurveyorsFeedbackEntry: Sendable, Equatable {
    /// The announcement kind, or nil when nothing was announced.
    public let kind: AnnouncementKind?
    /// The announcement text, or nil when nothing was announced.
    public let text: String?
    /// The haptic, or nil for none.
    public let haptic: HapticKind?
    /// The trigger: the control, the bare refusal code, "hint" or "level".
    public let trigger: String

    /// The entry of a routed `plan`.
    public init(_ plan: StarlightSurveyorsFeedbackPlan) {
        kind = plan.kind
        text = plan.text
        haptic = plan.haptic
        trigger = plan.trigger
    }
}
