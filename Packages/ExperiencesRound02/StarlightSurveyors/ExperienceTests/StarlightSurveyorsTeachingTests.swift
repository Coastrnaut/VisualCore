// StarlightSurveyorsTeachingTests — feature 545 (R02-G25-05) T-R02G2505-005 (agent D; FR-R02G2505-001 … 006, 008, 009,
// 010; SC-R02G2505-001 … 004; clarifications Q1 … Q5; research R12, R14, R15). On the simulator, through the one app's
// session host: the presenter's teaching and progression surface, ported from feature 535's Crystal Quarry teaching
// tests. The mirror is read after `describe` (the tests describe the current core themselves after every action so the
// presenter's latest core is the current one).
// Tutorial: level 1 (seed 0) opens with the `aim` instruction (`StarlightSurveyorsTutorialStep.aim.text`), which the
// panel and the description name; walking the certified plan moves it as the Core's rules say (the first accepted
// turn or zoom to `lock`, the first lock to `commit`), the winning commit to `done`; Dismiss through the presenter
// hides it and leaves the digest alone (the tutorial step is never in the digest). Hints: `showHint()` ("Hint") shows
// `StarlightSurveyorsPresenter.searchingText` while the detached search runs (awaited by a bounded poll of
// `hintSearch`, at most 10 s), then reveals levels 1, 2, 3 whose texts equal the Core's `hint(level:)` (level 1 names
// the kind of step: "Turn a gimbal", "Change the zoom" or "Lock the checkpoint"; level 2 adds which; level 3 the exact
// step); the digest never changes; any change of the play (an unlock included) hides the hint so the next press shows
// level 1, and a search started before the change never owns the hint afterwards; following the level-3 hints and then
// the commit hint wins level 1 within the certified length with 3 stars ("Best: 3 of 3 stars"), opens level 2 for the
// level picker, and a won play has no hint (`noHintText`, level 0). Failure: the first of level 1's set-ups (none, then
// proper prefixes of its certified plan) whose commit fails shows `StarlightSurveyorsFailureExplanation(play:)`'s text
// as the panel's explanation (the short words then "Undo the last action or retry the level."), which replaces the
// short failure line in the panel (the short words stay the status line), the description names it, and the failed
// play's hint is `StarlightSurveyorsHint.failedText`. Progression: the band ("Band b of 5"), goal ("Win in at most k
// turns and zooms for 3 stars", k the certified length: 3 in band 1, 5 in band 3) and stars lines and the description's
// mode, band, goal and stars sentences; the modes (Practice raises the budget to 24, Daily of 2027-01-01 opens its
// daily level 86 in daily mode although it is locked in the campaign, Campaign returns to the frontier); the Daily
// button's date is today's local date; a locked level, `level.next` on the last open level and an impossible date
// (2027-02-29) are refused in words ("that level is not open yet: win the level before it", "there is no next open
// level", "that date does not exist"), logged by code with the level number and change nothing; the level picker's
// "Level -" and "Level +" stay within the open levels; the panel lists the new identifiers once each. Fixed dates
// except the today check, no wall-clock assertion; each test short. Explicit types and plain loops (CI type-check
// rule). Synthetic data only. Since feature 546 (R02-G25-06, T-R02G2506-005, FR-R02G2506-009) the refusal lines are
// the feedback plan's sentences ("That level is not open yet, or there is no next open level." for both a locked
// level and no next open level, "That date does not exist.").
#if os(iOS)
import CoreGraphics
@testable import StarlightSurveyorsCore
@testable import StarlightSurveyorsExperience
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreExperienceHost

/// Helpers of the Starlight Surveyors teaching tests.
@MainActor
enum StarlightSurveyorsTeaching {
    /// The experience's shell.
    typealias Shell = StarlightSurveyorsTest.Shell
    /// The adapter.
    typealias Core = StarlightSurveyorsExperienceCore

    /// The fixed calendar day of the daily test: 365 days from 2026-01-01, (365 × 9) mod 100 + 1 = 86
    /// (clarification Q4's known value).
    nonisolated static let dailyDate: DateComponents = DateComponents(year: 2027, month: 1, day: 1)
    /// The daily level of ``dailyDate``.
    nonisolated static let dailyNumber: Int = 86
    /// The daily level's band (levels 81 … 100).
    nonisolated static let dailyBand: String = "Band 5 of 5"
    /// An impossible day (2027 is not a leap year).
    nonisolated static let impossibleDate: DateComponents = DateComponents(year: 2027, month: 2, day: 29)
    /// The practice budget (the kernel's maximum).
    nonisolated static let practiceBudget: Int = 24
    /// What level 1 of a turn, zoom or lock hint says (clarification Q1).
    nonisolated static let kindTexts: [String] = ["Turn a gimbal", "Change the zoom", "Lock the checkpoint"]
    /// The hint kinds that suggest a step of the plan.
    nonisolated static let stepKinds: [StarlightSurveyorsHintKind] = [.turn, .zoom, .lock]
    /// The identifiers feature 545 adds to the panel.
    nonisolated static let teachingIdentifiers: [String] = ["dismiss-tutorial", "hint", "hint-text", "band", "goal",
                                                            "stars", "mode", "campaign", "daily", "practice",
                                                            "level-minus", "level-picked", "level-plus", "play-level"]

    /// How many times the hint search is polled (at most 10 s in all with ``pollMilliseconds``).
    nonisolated static let pollLimit: Int = 1_000
    /// The pause between polls, milliseconds.
    nonisolated static let pollMilliseconds: Int = 10
    /// The most hint-guided steps tried when following the hints (level 1's plan of 3 turns and zooms and its locks,
    /// then the commit, with room to spare).
    nonisolated static let followLimit: Int = 16

    /// The panel message of a refusal with reason `code` sent by `control` (since feature 546 the feedback plan's
    /// sentence; `control` no longer changes it).
    static func refusalMessage(_ code: String, control: String? = nil) -> String {
        StarlightSurveyorsMirror.refusalMessage(code: code, control: control)
    }

    /// Opens level `number` (seed `number − 1`) at a small view (one frame drawn) and describes the opening.
    static func open(_ session: ExperienceSession, number: Int = 1) async throws -> Shell {
        let shell: Shell = try await StarlightSurveyorsTest.open(session, seed: UInt64(number - 1),
                                                                 size: CGSize(width: 360, height: 240))
        _ = try describe(shell)
        return shell
    }

    /// The current core of `shell`.
    static func core(_ shell: Shell) throws -> Core {
        try StarlightSurveyorsTest.core(shell)
    }

    /// Describes the current core of `shell` and returns the description.
    @discardableResult
    static func describe(_ shell: Shell) throws -> String {
        let current: Core = try StarlightSurveyorsTest.core(shell)
        return shell.presenter.describe(current)
    }

    /// Waits for the hint search under way (off the main actor) with a bounded poll; returns whether it finished.
    @discardableResult
    static func awaitSearch(_ presenter: StarlightSurveyorsPresenter) async throws -> Bool {
        var polls: Int = 0
        while presenter.hintSearch != nil && polls < pollLimit {
            try await Task.sleep(for: .milliseconds(pollMilliseconds))
            polls += 1
        }
        return presenter.hintSearch == nil
    }

    /// Presses "Hint" and waits for the search it started (a cached play reveals at once).
    static func pressHint(_ presenter: StarlightSurveyorsPresenter) async throws {
        presenter.showHint()
        let finished: Bool = try await awaitSearch(presenter)
        #expect(finished, "the hint search finishes within 10 s")
    }

    /// Sends kernel `action` through the presenter (the path of the controls), describes the result and returns it.
    @discardableResult
    static func send(_ action: StarlightSurveyorsAction, _ shell: Shell) throws -> ActionResult {
        let entry: (control: String, values: [Double]) = StarlightSurveyorsTest.control(action)
        let result: ActionResult = shell.presenter.send(entry.control, entry.values, port: shell.port)
        _ = try describe(shell)
        return result
    }

    /// The hint of level `level` for `core`'s play, computed directly by the Core with its certified plan.
    nonisolated static func hint(_ core: Core, level: Int) -> StarlightSurveyorsHint? {
        core.hint(level: level)
    }

    /// The hint texts of levels 1 … 3 for `core`'s play, computed directly by the Core.
    nonisolated static func expectedTexts(_ core: Core) -> [String?] {
        var texts: [String?] = []
        for level in 1...3 {
            let found: StarlightSurveyorsHint? = hint(core, level: level)
            texts.append(found?.text)
        }
        return texts
    }

    /// Whether `result` is a refusal with the reason `code` (read with or without the engine's prefix).
    static func isRefusal(_ result: ActionResult, _ code: String) -> Bool {
        !result.isAccepted && StarlightSurveyorsMirror.bareCode(result.code) == code
    }

    /// The first of level 1's set-ups (none, then proper prefixes of its certified plan) whose commit fails, found on
    /// a host-free core; nil when none does.
    static func failingSetUp() throws -> [StarlightSurveyorsAction]? {
        let plan: [StarlightSurveyorsAction] = try StarlightSurveyorsTest.certifiedPlan(1)
        for length in 0..<plan.count {
            let setUp: [StarlightSurveyorsAction] = Array(plan.prefix(length))
            var core: Core = try Core.opening(number: 1)
            var accepted: Bool = true
            let actions: [StarlightSurveyorsAction] = setUp + [.commit]
            for action in actions where accepted {
                let result: ActionResult = core.apply(StarlightSurveyorsTest.experienceAction(action))
                if result != .accepted { accepted = false }
            }
            if accepted && core.play.stage == .failed { return setUp }
        }
        return nil
    }
}

/// The teaching and progression tests of Starlight Surveyors' presenter and panel.
@MainActor
@Suite(.serialized) struct StarlightSurveyorsTeachingTests {
    /// The helpers.
    typealias Teaching = StarlightSurveyorsTeaching
    /// The adapter.
    typealias Core = StarlightSurveyorsExperienceCore
    /// The tutorial step.
    typealias Step = StarlightSurveyorsTutorialStep

    /// Level 1 opens with the tutorial's `aim` instruction, which the panel and the description name; the certified
    /// plan moves it as the Core's rules say (`aim` → `lock` → `commit`) and the winning commit ends it; Dismiss hides
    /// it and leaves the digest alone (FR-R02G2505-001, SC-R02G2505-001).
    @Test func levelOneTutorialShownAdvancedAndDismissed() async throws {
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await Teaching.open(session, number: 1)
        let presenter: StarlightSurveyorsPresenter = shell.presenter
        let opening: Core = try Teaching.core(shell)
        #expect(opening.levelNumber == 1)
        #expect(opening.tutorial == .aim)
        #expect(opening.play.stage == .playing)
        let first: String = Step.aim.text
        #expect(first.hasPrefix("Aim the observatory: turn a gimbal"), "\(first)")
        #expect(first != StarlightSurveyorsPresenter.tutorial, "the step text replaces the single sentence")
        #expect(presenter.mirror.tutorialText == first, "\(presenter.mirror.tutorialText ?? "nil")")
        #expect(presenter.mirror.hintLevel == 0)
        #expect(presenter.mirror.hintText == nil)
        #expect(presenter.mirror.explanation == nil)
        let text: String = try Teaching.describe(shell)
        #expect(text.hasPrefix("Starlight Surveyors level 1. "), "\(text)")
        #expect(text.contains("Tutorial: " + first + "."), "\(text)")

        // The certified plan moves the step as the Core's rules say; every step it reaches is shown.
        let plan: [StarlightSurveyorsAction] = try StarlightSurveyorsTest.certifiedPlan(1)
        var expected: Step = .aim
        var locks: Int = 0
        var seen: [Step] = [.aim]
        for action in plan {
            let result: ActionResult = try Teaching.send(action, shell)
            #expect(result == .accepted, "\(action): \(result.code)")
            if action == .lock { locks += 1 }
            expected = expected.advanced(afterAction: Step.advances(action), locksThisOpening: locks, ended: false)
            if !seen.contains(expected) { seen.append(expected) }
            let step: Step = try Teaching.core(shell).tutorial
            #expect(step == expected, "after \(action): \(step)")
            #expect(presenter.mirror.tutorialText == expected.text, "\(presenter.mirror.tutorialText ?? "nil")")
        }
        #expect(seen == [.aim, .lock, .commit], "level 1's plan goes aim → lock → commit: \(seen)")
        let commitText: String = try Teaching.describe(shell)
        #expect(commitText.contains("Tutorial: " + Step.commit.text), "\(commitText)")

        // Dismiss hides the tutorial; the digest stays (the tutorial step is never in it).
        let digest: String = try StarlightSurveyorsTest.digest(shell)
        let dismissed: ActionResult = presenter.dismissTutorial(port: shell.port)
        #expect(dismissed == .accepted, "\(dismissed.code)")
        let dismissedText: String = try Teaching.describe(shell)
        #expect(try Teaching.core(shell).tutorial == .done)
        #expect(presenter.mirror.tutorialText == nil)
        #expect(!dismissedText.contains("Tutorial: "), "\(dismissedText)")
        #expect(try StarlightSurveyorsTest.digest(shell) == digest, "the tutorial step is not in the digest")
    }

    /// Hint presses show the searching text, then levels 1, 2, 3 whose texts equal the Core's (level 1 names the kind
    /// of step, level 2 adds which, level 3 the exact step); hints leave the state alone, and a change of the play —
    /// the followed hint, or an unlock — hides the hint so the next press shows level 1 again (FR-R02G2505-002,
    /// SC-R02G2505-002).
    @Test func hintLevelsInTurnThenResetByAPlayChange() async throws {
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await Teaching.open(session, number: 1)
        let presenter: StarlightSurveyorsPresenter = shell.presenter
        let opening: Core = try Teaching.core(shell)
        let expected: [String?] = Teaching.expectedTexts(opening)
        let kindText: String = try #require(expected[0], "level 1's opening has a hint")
        #expect(Teaching.kindTexts.contains(kindText), "\(kindText)")
        let whichText: String = try #require(expected[1], "level 1's opening has a level-2 hint")
        #expect(whichText != kindText, "level 2 adds which: \(whichText)")
        let exactText: String = try #require(expected[2], "level 1's opening has a level-3 hint")
        #expect(exactText != whichText, "level 3 names the exact step: \(exactText)")
        #expect(exactText.hasPrefix(whichText), "level 3 extends level 2: \(exactText)")
        let digest: String = try StarlightSurveyorsTest.digest(shell)

        // The first press starts the search off the main actor and reads the searching text meanwhile.
        presenter.showHint()
        #expect(presenter.hintSearch != nil, "the search runs off the main actor")
        #expect(presenter.mirror.hintLevel == 1)
        #expect(presenter.mirror.hintText == StarlightSurveyorsPresenter.searchingText)
        #expect(StarlightSurveyorsPresenter.searchingText == "Finding a hint…")
        let finished: Bool = try await Teaching.awaitSearch(presenter)
        #expect(finished, "the hint search finishes within 10 s")
        for hintLevel in 1...3 {
            if hintLevel > 1 { try await Teaching.pressHint(presenter) }
            let want: String = try #require(expected[hintLevel - 1], "level 1's opening has hint \(hintLevel)")
            #expect(presenter.mirror.hintLevel == hintLevel)
            #expect(presenter.mirror.hintText == want, "\(presenter.mirror.hintText ?? "nil")")
            let text: String = try Teaching.describe(shell)
            #expect(text.contains("Hint \(hintLevel) of 3: " + want), "\(text)")
            #expect(try StarlightSurveyorsTest.digest(shell) == digest, "hint \(hintLevel) leaves the state alone")
        }
        // A fourth press stays at level 3.
        try await Teaching.pressHint(presenter)
        #expect(presenter.mirror.hintLevel == 3)
        // The nonisolated search gives the same three texts.
        let searched: [String]? = StarlightSurveyorsPresenter.hintTexts(opening.play, certified: opening.certifiedMoves)
        #expect(searched == [kindText, whichText, exactText], "\(searched ?? [])")

        // Following the level-3 hint changes the play: the hint is hidden on the next describe.
        let hint: StarlightSurveyorsHint = try #require(Teaching.hint(opening, level: 3))
        #expect(Teaching.stepKinds.contains(hint.kind), "\(hint.kind)")
        let action: StarlightSurveyorsAction = try #require(hint.action)
        let followed: ActionResult = try Teaching.send(action, shell)
        #expect(followed == .accepted, "\(followed.code)")
        #expect(presenter.mirror.hintLevel == 0)
        #expect(presenter.mirror.hintText == nil)
        #expect(presenter.hintSearch == nil)

        // The next press starts again at level 1, for the new play.
        let changed: Core = try Teaching.core(shell)
        let wantAfter: String? = Teaching.expectedTexts(changed)[0]
        try await Teaching.pressHint(presenter)
        #expect(presenter.mirror.hintLevel == 1)
        #expect(presenter.mirror.hintText == wantAfter, "\(presenter.mirror.hintText ?? "nil")")

        // An unlock is a change of the play too: lock where the plan locks, show a hint, unlock.
        let plan: [StarlightSurveyorsAction] = try StarlightSurveyorsTest.certifiedPlan(1)
        let firstLock: Int = try #require(plan.firstIndex(of: .lock), "level 1's plan locks a checkpoint")
        var index: Int = 1
        while index <= firstLock {
            let result: ActionResult = try Teaching.send(plan[index], shell)
            #expect(result == .accepted, "\(plan[index]): \(result.code)")
            index += 1
        }
        try await Teaching.pressHint(presenter)
        try await Teaching.pressHint(presenter)
        #expect(presenter.mirror.hintLevel == 2)
        let unlocked: ActionResult = try Teaching.send(.unlock, shell)
        #expect(unlocked == .accepted, "\(unlocked.code)")
        #expect(presenter.mirror.hintLevel == 0, "an unlock hides the hint")
        #expect(presenter.mirror.hintText == nil)
        try await Teaching.pressHint(presenter)
        #expect(presenter.mirror.hintLevel == 1, "the next press starts at level 1")
        let wantUnlocked: String? = Teaching.expectedTexts(try Teaching.core(shell))[0]
        #expect(presenter.mirror.hintText == wantUnlocked, "\(presenter.mirror.hintText ?? "nil")")
    }

    /// A search started before a change of the play never owns the hint: the change hides it and retires the search,
    /// and the next press searches the new play and shows its level-1 hint (FR-R02G2505-002, 009).
    @Test func staleSearchNeverOwnsTheHint() async throws {
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await Teaching.open(session, number: 1)
        let presenter: StarlightSurveyorsPresenter = shell.presenter
        let opening: Core = try Teaching.core(shell)
        let first: StarlightSurveyorsAction = try #require(try StarlightSurveyorsTest.certifiedPlan(1).first)

        presenter.showHint()
        let generation: Int = presenter.hintGeneration
        #expect(presenter.mirror.hintText == StarlightSurveyorsPresenter.searchingText)
        let changedResult: ActionResult = try Teaching.send(first, shell)
        #expect(changedResult == .accepted, "\(changedResult.code)")
        #expect(presenter.hintGeneration > generation, "the change retires the running search")
        #expect(presenter.hintSearch == nil)
        #expect(presenter.mirror.hintLevel == 0)
        #expect(presenter.mirror.hintText == nil)

        let changed: Core = try Teaching.core(shell)
        #expect(changed.play != opening.play)
        let want: String? = Teaching.expectedTexts(changed)[0]
        try await Teaching.pressHint(presenter)
        #expect(presenter.mirror.hintLevel == 1)
        #expect(presenter.mirror.hintText == want, "\(presenter.mirror.hintText ?? "nil")")
        // The retired search may finish later; it changes nothing.
        try await Task.sleep(for: .milliseconds(50))
        #expect(presenter.mirror.hintLevel == 1)
        #expect(presenter.mirror.hintText == want, "\(presenter.mirror.hintText ?? "nil")")
    }

    /// Following the level-3 hints, then the commit hint, wins level 1 within the certified length: the stars line
    /// reads "Best: 3 of 3 stars", the tutorial ends, the picker offers level 2 and Play level opens it, and a won play
    /// has no hint (FR-R02G2505-001, 002, 004; SC-R02G2505-002, 004).
    @Test func followingLevelThreeHintsWinsWithThreeStars() async throws {
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await Teaching.open(session, number: 1)
        let presenter: StarlightSurveyorsPresenter = shell.presenter
        #expect(presenter.mirror.starsLabel == "Best: not won yet")
        #expect(presenter.mirror.bestStars == 0)
        var spent: Int = 0
        var committed: Bool = false
        for _ in 0..<Teaching.followLimit {
            let core: Core = try Teaching.core(shell)
            guard core.play.stage == .playing else { break }
            let direct: StarlightSurveyorsHint = try #require(Teaching.hint(core, level: 3))
            for _ in 0..<3 { try await Teaching.pressHint(presenter) }
            #expect(presenter.mirror.hintLevel == 3)
            #expect(presenter.mirror.hintText == direct.text, "\(presenter.mirror.hintText ?? "nil")")
            let action: StarlightSurveyorsAction = try #require(direct.action, "\(direct.text)")
            if direct.kind == .commit {
                #expect(direct.text == StarlightSurveyorsHint.commitText)
                committed = true
            } else {
                #expect(Teaching.stepKinds.contains(direct.kind), "\(direct.text)")
                if direct.kind == .turn || direct.kind == .zoom { spent += 1 }
            }
            let result: ActionResult = try Teaching.send(action, shell)
            #expect(result == .accepted, "\(direct.text): \(result.code)")
            guard result == .accepted else { break }
        }
        let won: Core = try Teaching.core(shell)
        #expect(committed, "the hints end with the commit")
        #expect(won.play.stage == .won, "\(won.play.stage)")
        #expect(spent <= won.certifiedActionCount, "\(spent) turns and zooms, certified \(won.certifiedActionCount)")
        #expect(won.progress.stars(of: 1) == 3)
        #expect(presenter.mirror.bestStars == 3)
        #expect(presenter.mirror.starsLabel == "Best: 3 of 3 stars")
        #expect(won.tutorial == .done)
        #expect(presenter.mirror.tutorialText == nil, "the end of the level ends the tutorial")
        let text: String = try Teaching.describe(shell)
        #expect(text.contains("Best: 3 of 3 stars."), "\(text)")

        // A won play has no hint.
        try await Teaching.pressHint(presenter)
        #expect(presenter.mirror.hintLevel == 0)
        #expect(presenter.mirror.hintText == StarlightSurveyorsPresenter.noHintText)

        // The campaign win opened level 2: the picker reaches it and Play level opens it.
        #expect(won.progress.frontier == 2)
        #expect(presenter.mirror.frontier == 2)
        #expect(presenter.mirror.stars[1] == 3)
        #expect(presenter.mirror.levelLabel(1) == "Level 1, band 1, 3 of 3 stars")
        #expect(presenter.mirror.levelLabel(2) == "Level 2, band 1")
        presenter.mirror.movePicked(1)
        #expect(presenter.mirror.pickedLevel == 2, "Level + reaches the newly opened level")
        presenter.mirror.movePicked(1)
        #expect(presenter.mirror.pickedLevel == 2, "Level + stops at the frontier")
        let picked: ActionResult = presenter.selectLevel(presenter.mirror.pickedLevel, port: shell.port)
        #expect(picked == .accepted, "\(picked.code)")
        _ = try Teaching.describe(shell)
        #expect(try Teaching.core(shell).levelNumber == 2)
        #expect(presenter.mirror.levelNumber == 2)
        #expect(presenter.mirror.pickedLevel == 2)
        #expect(presenter.mirror.starsLabel == "Best: not won yet")
        #expect(presenter.mirror.hintText == nil, "a new level hides the hint")
        #expect(presenter.mirror.tutorialText == Step.aim.text, "level 2 carries the tutorial")
    }

    /// A failing commit at level 1: the panel's explanation equals `StarlightSurveyorsFailureExplanation(play:)`'s text
    /// and replaces the short failure line in the panel (the short words stay the status line), the description names
    /// it, and the failed play's hint is the undo-or-retry advice (FR-R02G2505-003, 010; SC-R02G2505-003).
    @Test func failedCommitShowsTheExplanation() async throws {
        let setUp: [StarlightSurveyorsAction] = try #require(try Teaching.failingSetUp(),
                                                             "a set-up of level 1 whose commit fails")
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await Teaching.open(session, number: 1)
        let presenter: StarlightSurveyorsPresenter = shell.presenter
        #expect(presenter.mirror.explanation == nil)
        for action in setUp {
            let result: ActionResult = try Teaching.send(action, shell)
            #expect(result == .accepted, "\(result.code)")
        }
        #expect(presenter.mirror.explanation == nil, "no explanation before the commit fails")
        let committed: ActionResult = try Teaching.send(.commit, shell)
        #expect(committed == .accepted, "\(committed.code)")
        let failed: Core = try Teaching.core(shell)
        try #require(failed.play.stage == .failed, "the commit fails: \(failed.play.stage)")
        let want: String = try #require(StarlightSurveyorsFailureExplanation(play: failed.play)?.text)
        #expect(failed.failureExplanation?.text == want)
        #expect(StarlightSurveyorsFailureExplanation.advice == "Undo the last action or retry the level.")
        #expect(want.hasSuffix(" " + StarlightSurveyorsFailureExplanation.advice), "\(want)")
        #expect(presenter.mirror.explanation == want, "\(presenter.mirror.explanation ?? "nil")")
        let short: String = try #require(presenter.mirror.failureText, "the short failure words stay the status line")
        #expect(short == StarlightSurveyorsMirror.failureText(failed.play.failure, level: failed.play.level))
        #expect(presenter.mirror.status == "Failed: " + short)
        #expect(want == short + " " + StarlightSurveyorsFailureExplanation.advice, "\(want)")
        let text: String = try Teaching.describe(shell)
        #expect(text.contains(want), "\(text)")
        #expect(presenter.mirror.tutorialText == nil, "a failed commit ends the tutorial")

        try await Teaching.pressHint(presenter)
        #expect(presenter.mirror.hintLevel == 1)
        #expect(presenter.mirror.hintText == StarlightSurveyorsHint.failedText)
    }

    /// Level 1 is band 1 and level 41 band 3; the goal line is "Win in at most k turns and zooms for 3 stars" with the
    /// certified length (3 and 5); the stars line reads "Best: not won yet"; the description includes the mode, band,
    /// goal and stars sentences (FR-R02G2505-004, SC-R02G2505-004).
    @Test func bandGoalAndStarsLines() async throws {
        #expect(StarlightSurveyorsMirror.goalText(certified: 4) == "Win in at most 4 turns and zooms for 3 stars")
        let numbers: [Int] = [1, 41]
        let bands: [String] = ["Band 1 of 5", "Band 3 of 5"]
        let lengths: [Int] = [3, 5]
        let goals: [String] = ["Win in at most 3 turns and zooms for 3 stars",
                               "Win in at most 5 turns and zooms for 3 stars"]
        for index in numbers.indices {
            let number: Int = numbers[index]
            let session = ExperienceSession()
            defer { session.close() }
            let shell = try await Teaching.open(session, number: number)
            let core: Core = try Teaching.core(shell)
            let mirror: StarlightSurveyorsMirror = shell.presenter.mirror
            #expect(core.levelNumber == number)
            #expect(mirror.band == StarlightSurveyorsProgress.band(of: number))
            #expect(mirror.bandLabel == bands[index], "level \(number): \(mirror.bandLabel)")
            #expect(core.certifiedActionCount == lengths[index], "the certified lengths are 3 and 5 in bands 1, 3")
            let goal: String = StarlightSurveyorsMirror.goalText(certified: core.certifiedActionCount)
            #expect(goal == goals[index], "\(goal)")
            #expect(mirror.goalLabel == goal, "\(mirror.goalLabel)")
            #expect(mirror.modeLabel == "Mode: campaign")
            #expect(mirror.starsLabel == "Best: not won yet")
            let text: String = try Teaching.describe(shell)
            #expect(text.contains("Mode: campaign."), "\(text)")
            #expect(text.contains(bands[index] + "."), "\(text)")
            #expect(text.contains(goal + "."), "\(text)")
            #expect(text.contains("Best: not won yet."), "\(text)")
        }
    }

    /// Practice replays the current level with the budget raised to 24; Daily of 2027-01-01 opens its daily level 86
    /// in daily mode (locked in the campaign, still playable); Campaign returns to the campaign's frontier
    /// (FR-R02G2505-005, 006; SC-R02G2505-004).
    @Test func modeButtonsPracticeDailyCampaign() async throws {
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await Teaching.open(session, number: 1)
        let presenter: StarlightSurveyorsPresenter = shell.presenter
        #expect(presenter.mirror.modeLabel == "Mode: campaign")
        #expect(try Teaching.core(shell).progress.frontier == 1)
        let campaignBudget: Int = try Core.level(number: 1).budget
        #expect(campaignBudget <= Teaching.practiceBudget)

        let practice: ActionResult = presenter.playPractice(port: shell.port)
        #expect(practice == .accepted, "\(practice.code)")
        let practisedText: String = try Teaching.describe(shell)
        let practised: Core = try Teaching.core(shell)
        #expect(practised.levelNumber == 1)
        #expect(practised.mode == .practice)
        #expect(StarlightSurveyorsMode.practiceBudget == Teaching.practiceBudget)
        #expect(practised.play.level.budget == Teaching.practiceBudget)
        #expect(practised.play.actionsLeft == Teaching.practiceBudget)
        #expect(presenter.mirror.budget == Teaching.practiceBudget)
        #expect(presenter.mirror.modeLabel == "Mode: practice")
        #expect(practisedText.contains("Mode: practice."), "\(practisedText)")

        let date: DateComponents = Teaching.dailyDate
        let dailyNumber: Int? = StarlightSurveyorsProgress.dailyLevel(year: date.year ?? 0, month: date.month ?? 0,
                                                                      day: date.day ?? 0)
        #expect(dailyNumber == Teaching.dailyNumber)
        #expect(StarlightSurveyorsPresenter.dateValues(date) == [2027, 1, 1])
        let daily: ActionResult = presenter.playDaily(port: shell.port, date: date)
        #expect(daily == .accepted, "\(daily.code)")
        let dailyText: String = try Teaching.describe(shell)
        let dailyCore: Core = try Teaching.core(shell)
        #expect(dailyCore.levelNumber == Teaching.dailyNumber)
        #expect(dailyCore.mode == .daily(level: Teaching.dailyNumber))
        #expect(dailyCore.progress.frontier == 1, "a daily level is not opened")
        #expect(presenter.mirror.levelNumber == Teaching.dailyNumber)
        #expect(presenter.mirror.modeLabel == "Mode: daily")
        #expect(presenter.mirror.bandLabel == Teaching.dailyBand)
        #expect(presenter.mirror.tutorialText == nil, "level 86 carries no tutorial")
        #expect(dailyText.hasPrefix("Starlight Surveyors level \(Teaching.dailyNumber). "), "\(dailyText)")
        #expect(dailyText.contains("Mode: daily."), "\(dailyText)")
        #expect(dailyText.contains(Teaching.dailyBand + "."), "\(dailyText)")

        let campaign: ActionResult = presenter.playCampaign(port: shell.port)
        #expect(campaign == .accepted, "\(campaign.code)")
        _ = try Teaching.describe(shell)
        let back: Core = try Teaching.core(shell)
        #expect(back.mode == .campaign)
        #expect(back.levelNumber == 1, "level 86 is not open, so Campaign goes to the frontier")
        #expect(back.play.level.budget == campaignBudget)
        #expect(presenter.mirror.modeLabel == "Mode: campaign")
        #expect(presenter.mirror.message == nil)
        #expect(presenter.refusalLog.isEmpty)
    }

    /// The local date the Daily button sends is today's Gregorian year, month and day (the presenter reads the clock;
    /// the core never does), and the adapter accepts it (FR-R02G2505-005).
    @Test func dailyButtonSendsTodaysLocalDate() async throws {
        let today: DateComponents = StarlightSurveyorsPresenter.today()
        let values: [Double] = StarlightSurveyorsPresenter.dateValues(today)
        #expect(values.count == 3)
        let year: Int = today.year ?? 0
        let month: Int = today.month ?? 0
        let day: Int = today.day ?? 0
        #expect(values == [Double(year), Double(month), Double(day)])
        let want: Int = try #require(StarlightSurveyorsProgress.dailyLevel(year: year, month: month, day: day),
                                     "today is a valid date")
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await Teaching.open(session, number: 1)
        let sent: ActionResult = shell.presenter.playDaily(port: shell.port)
        _ = try Teaching.describe(shell)
        #expect(sent == .accepted, "\(sent.code)")
        // The day can roll over between the reads only at midnight: the level is today's before or after the send.
        let later: DateComponents = StarlightSurveyorsPresenter.today()
        let wantLater: Int? = StarlightSurveyorsProgress.dailyLevel(year: later.year ?? 0, month: later.month ?? 0,
                                                                    day: later.day ?? 0)
        let core: Core = try Teaching.core(shell)
        #expect(core.levelNumber == want || core.levelNumber == wantLater, "\(core.levelNumber)")
        #expect(core.mode == .daily(level: core.levelNumber))
        #expect(shell.presenter.mirror.levelNumber == core.levelNumber)
        #expect(shell.presenter.mirror.modeLabel == "Mode: daily")
    }

    /// Selecting a locked level (the level picker's Play level) is refused in words, logged by code with the level
    /// number and changes nothing; "Level -" and "Level +" stay within the open levels (FR-R02G2505-004, 009).
    @Test func lockedLevelRefusedInWords() async throws {
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await Teaching.open(session, number: 1)
        let presenter: StarlightSurveyorsPresenter = shell.presenter
        let before: Core = try Teaching.core(shell)
        #expect(before.progress.frontier == 1)
        #expect(presenter.mirror.frontier == 1)
        #expect(presenter.mirror.pickedLevel == 1)
        presenter.mirror.movePicked(1)
        #expect(presenter.mirror.pickedLevel == 1, "Level + stops at the frontier")
        presenter.mirror.movePicked(-1)
        #expect(presenter.mirror.pickedLevel == 1, "Level - stops at level 1")
        #expect(presenter.mirror.levelLabel(1) == "Level 1, band 1")
        let digest: String = try StarlightSurveyorsTest.digest(shell)
        let locked: ActionResult = presenter.selectLevel(2, port: shell.port)
        _ = try Teaching.describe(shell)
        let code: String = StarlightSurveyorsMirror.lockedCode
        #expect(code == "r02-g25.locked")
        #expect(Teaching.isRefusal(locked, code), "\(locked.code)")
        #expect(StarlightSurveyorsMirror.refusalText(code: code, control: "level.select")
            == "That level is not open yet, or there is no next open level.")
        let message: String = Teaching.refusalMessage(code, control: "level.select")
        #expect(message == "That level is not open yet, or there is no next open level.")
        #expect(presenter.mirror.message == message, "\(presenter.mirror.message ?? "nil")")
        #expect(presenter.refusalLog.last == StarlightSurveyorsRefusalEntry(code: code, levelNumber: 1))
        let text: String = try Teaching.describe(shell)
        #expect(text.contains(message), "\(text)")
        #expect(try Teaching.core(shell) == before, "a refused pick changes nothing")
        #expect(try StarlightSurveyorsTest.digest(shell) == digest)
        #expect(presenter.mirror.levelNumber == 1)
    }

    /// Next level on the last open level (level 1, nothing won) is refused as locked, in words ("there is no next open
    /// level"), and changes nothing (FR-R02G2505-004, 009).
    @Test func nextLevelOnTheLastOpenLevelRefusedInWords() async throws {
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await Teaching.open(session, number: 1)
        let presenter: StarlightSurveyorsPresenter = shell.presenter
        let before: Core = try Teaching.core(shell)
        #expect(before.progress.nextOpen(after: 1) == nil)
        let digest: String = try StarlightSurveyorsTest.digest(shell)
        let refused: ActionResult = presenter.send("level.next", [], port: shell.port)
        _ = try Teaching.describe(shell)
        let code: String = StarlightSurveyorsMirror.lockedCode
        #expect(Teaching.isRefusal(refused, code), "\(refused.code)")
        let message: String = try #require(presenter.mirror.message)
        #expect(message == Teaching.refusalMessage(code, control: "level.next"))
        #expect(message == "That level is not open yet, or there is no next open level.", "\(message)")
        #expect(presenter.refusalLog.last == StarlightSurveyorsRefusalEntry(code: code, levelNumber: 1))
        #expect(try Teaching.core(shell) == before, "a refused next level changes nothing")
        #expect(try StarlightSurveyorsTest.digest(shell) == digest)
        #expect(presenter.mirror.levelNumber == 1)
    }

    /// An impossible date (2027-02-29) is refused in words, logged by code and changes nothing (FR-R02G2505-005, 009).
    @Test func impossibleDateRefusedInWords() async throws {
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await Teaching.open(session, number: 1)
        let presenter: StarlightSurveyorsPresenter = shell.presenter
        let before: Core = try Teaching.core(shell)
        let digest: String = try StarlightSurveyorsTest.digest(shell)
        let refused: ActionResult = presenter.playDaily(port: shell.port, date: Teaching.impossibleDate)
        _ = try Teaching.describe(shell)
        let code: String = StarlightSurveyorsMirror.dateCode
        #expect(code == "r02-g25.date")
        #expect(Teaching.isRefusal(refused, code), "\(refused.code)")
        let message: String = Teaching.refusalMessage(code)
        #expect(message == "That date does not exist.")
        #expect(presenter.mirror.message == message, "\(presenter.mirror.message ?? "nil")")
        #expect(presenter.refusalLog.last == StarlightSurveyorsRefusalEntry(code: code, levelNumber: 1))
        #expect(try Teaching.core(shell) == before, "a refused date changes nothing")
        #expect(try StarlightSurveyorsTest.digest(shell) == digest)
        #expect(presenter.mirror.modeLabel == "Mode: campaign")
    }

    /// The panel names the teaching and progression controls once each (Buttons, never a segmented picker or a
    /// stepper), and the feature 543 and 544 names stay (FR-R02G2505-008).
    @Test func panelListsTheTeachingIdentifiersOnce() {
        let names: [String] = StarlightSurveyorsControls.identifierNames
        #expect(Set(names).count == names.count, "every identifier name is listed once")
        for name in Teaching.teachingIdentifiers {
            #expect(names.contains(name), "\(name)")
        }
        let kept: [String] = ["tutorial", "failure", "message", "preview", "pose", "text-line", "inspect-next-star",
                              "inspect-none", "lock", "unlock", "commit", "next-level", "reset-view"]
        for name in kept {
            #expect(names.contains(name), "\(name)")
        }
    }
}
#endif
