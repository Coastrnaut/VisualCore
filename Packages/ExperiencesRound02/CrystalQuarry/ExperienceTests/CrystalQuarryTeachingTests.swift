// CrystalQuarryTeachingTests — feature 535 (R02-G24-05) T-R02G2405-005 (FR-R02G2405-001 … 006, 008, 009, 010;
// SC-R02G2405-001 … 004; clarifications Q1 … Q5). On the simulator, through the one app's session host: the presenter's
// teaching and progression surface, ported from feature 525's Erosion Painter teaching tests. The mirror is read after
// `describe` (the tests describe the current core themselves after every action so the presenter's latest core is the
// current one).
// Tutorial: level 1 (seed 0) opens with the `cleave` instruction (`CrystalQuarryTutorialStep.cleave.text`), which the
// panel and the description name; the first accepted split or lift advances it to `lift`, the second to `recover`, the
// winning commit to `done`; Dismiss through the presenter hides it and leaves the digest alone (the tutorial step is
// never in the digest). Hints: `showHint()` ("Hint") shows `CrystalQuarryPresenter.searchingText` while the detached
// search runs (awaited by a bounded poll of `hintSearch`, at most 10 s), then reveals levels 1, 2, 3 whose texts equal
// `CrystalQuarryHints.hint(level:play:certified:)` with the core's certified plan (level 1 names the kind of step:
// "Choose another cleavage plane", "Split a piece" or "Lift a piece"; level 2 adds where; level 3 the exact step); the
// digest never changes; any change of the play (a select included) hides the hint so the next press shows level 1, and
// a search started before the change never owns the hint afterwards; following the level-3 hints and then the commit
// hint wins level 1 within the certified length with 3 stars ("Best: 3 of 3 stars"), opens level 2 for the level
// picker, and a won play has no hint (`noHintText`, level 0). Failure: the first of level 1's set-ups (none, then
// proper prefixes of its certified plan) whose commit fails shows `CrystalQuarryFailureExplanation(play:)`'s text as
// the panel's explanation (the short words then "Undo the last action or retry the level."), which replaces the short
// failure line in the panel (the short words stay the status line), the description names it, and the failed play's
// hint is `CrystalQuarryHint.failedText`. Progression: the band ("Band b of 5"), goal ("Win in at most k actions for 3
// stars", "1 action" in the singular, k the certified length: 2 in band 1, 3 in band 3) and stars lines and the
// description's mode, band, goal and stars sentences; the modes (Practice raises the budget to 24, Daily of 2027-01-01
// opens its daily level 96 in daily mode although it is locked in the campaign, Campaign returns to the frontier); the
// Daily button's date is today's local date; a locked level, `level.next` on the last open level and an impossible date
// (2027-02-29) are refused in words ("that level is not open yet", "that date cannot be used"), logged by code with the
// level number and change nothing; the level picker's "Level -" and "Level +" stay within the open levels; the panel
// lists the new identifiers once each. Fixed dates except the today check, no wall-clock assertion; each test short.
// Explicit types and plain loops (CI type-check rule). Synthetic data only. Since feature 536 (R02-G24-06,
// T-R02G2406-005, FR-R02G2406-009) the refusal lines are the feedback plan's sentences ("That level is not open yet, or
// there is no next open level.", "That date cannot be used.").
#if os(iOS)
import CoreGraphics
import CrystalQuarryCore
@testable import CrystalQuarryExperience
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreExperienceHost

/// Helpers of the Crystal Quarry teaching tests.
@MainActor
enum CrystalQuarryTeaching {
    /// The experience's shell.
    typealias Shell = CrystalQuarryTest.Shell
    /// The adapter.
    typealias Core = CrystalQuarryExperienceCore

    /// The fixed calendar day of the daily test: 365 days from 2026-01-01, (365 × 3) mod 100 + 1 = 96
    /// (clarification Q4's known value).
    nonisolated static let dailyDate: DateComponents = DateComponents(year: 2027, month: 1, day: 1)
    /// The daily level of ``dailyDate``.
    nonisolated static let dailyNumber: Int = 96
    /// The daily level's band (levels 81 … 100).
    nonisolated static let dailyBand: String = "Band 5 of 5"
    /// An impossible day (2027 is not a leap year).
    nonisolated static let impossibleDate: DateComponents = DateComponents(year: 2027, month: 2, day: 29)
    /// The practice budget (the kernel's maximum).
    nonisolated static let practiceBudget: Int = 24
    /// What level 1 of a select, split or lift hint says (clarification Q1).
    nonisolated static let kindTexts: [String] = ["Choose another cleavage plane", "Split a piece", "Lift a piece"]
    /// The part-of-the-lattice words a level-2 split or lift hint adds (clarification Q1).
    nonisolated static let quadrants: [String] = ["in the upper left", "in the upper right", "in the lower left",
                                                  "in the lower right"]
    /// The hint kinds that suggest a planning action.
    nonisolated static let planningKinds: [CrystalQuarryHintKind] = [.select, .split, .lift]
    /// The identifiers feature 535 adds to the panel.
    nonisolated static let teachingIdentifiers: [String] = ["dismiss-tutorial", "hint", "hint-text", "band", "stars",
                                                            "goal", "mode", "campaign", "daily", "practice",
                                                            "level-minus", "level-picked", "level-plus", "play-level"]

    /// How many times the hint search is polled (at most 10 s in all with ``pollMilliseconds``).
    nonisolated static let pollLimit: Int = 1_000
    /// The pause between polls, milliseconds.
    nonisolated static let pollMilliseconds: Int = 10
    /// The most hint-guided steps tried when following the hints (at most 4 planning moves, a select before each
    /// split, then the commit).
    nonisolated static let followLimit: Int = 10

    /// The panel message of a refusal with reason `code` (since feature 536 the feedback plan's sentence).
    static func refusalMessage(_ code: String) -> String {
        CrystalQuarryMirror.refusalMessage(code: code)
    }

    /// Opens level `number` (seed `number − 1`) at a small view (one frame drawn) and describes the opening.
    static func open(_ session: ExperienceSession, number: Int = 1) async throws -> Shell {
        let shell: Shell = try await CrystalQuarryTest.open(session, seed: UInt64(number - 1),
                                                            size: CGSize(width: 360, height: 240))
        _ = try describe(shell)
        return shell
    }

    /// The current core of `shell`.
    static func core(_ shell: Shell) throws -> Core {
        try CrystalQuarryTest.core(shell)
    }

    /// Describes the current core of `shell` and returns the description.
    @discardableResult
    static func describe(_ shell: Shell) throws -> String {
        let current: Core = try CrystalQuarryTest.core(shell)
        return shell.presenter.describe(current)
    }

    /// Waits for the hint search under way (off the main actor) with a bounded poll; returns whether it finished.
    @discardableResult
    static func awaitSearch(_ presenter: CrystalQuarryPresenter) async throws -> Bool {
        var polls: Int = 0
        while presenter.hintSearch != nil && polls < pollLimit {
            try await Task.sleep(for: .milliseconds(pollMilliseconds))
            polls += 1
        }
        return presenter.hintSearch == nil
    }

    /// Presses "Hint" and waits for the search it started (a cached play reveals at once).
    static func pressHint(_ presenter: CrystalQuarryPresenter) async throws {
        presenter.showHint()
        let finished: Bool = try await awaitSearch(presenter)
        #expect(finished, "the hint search finishes within 10 s")
    }

    /// Sends kernel `action` through the presenter (the path of the controls), describes the result and returns it.
    @discardableResult
    static func send(_ action: CrystalQuarryAction, _ shell: Shell) throws -> ActionResult {
        let level: CrystalQuarryLevel = try core(shell).play.level
        let entry: (control: String, values: [Double]) = CrystalQuarryTest.control(action, level: level)
        let result: ActionResult = shell.presenter.send(entry.control, entry.values, port: shell.port)
        _ = try describe(shell)
        return result
    }

    /// The hint of level `level` for `core`'s play, computed directly by the hint engine with the core's certified
    /// plan.
    nonisolated static func hint(_ core: Core, level: Int) -> CrystalQuarryHint? {
        CrystalQuarryHints.hint(level: level, play: core.play, certified: core.certifiedMoves)
    }

    /// The hint texts of levels 1 … 3 for `core`'s play, computed directly by the hint engine.
    nonisolated static func expectedTexts(_ core: Core) -> [String?] {
        var texts: [String?] = []
        for level in 1...3 {
            let found: CrystalQuarryHint? = hint(core, level: level)
            texts.append(found?.text)
        }
        return texts
    }

    /// Whether `result` is a refusal with the reason `code` (read with or without the engine's prefix).
    static func isRefusal(_ result: ActionResult, _ code: String) -> Bool {
        !result.isAccepted && CrystalQuarryMirror.bareCode(result.code) == code
    }

    /// The first of level 1's set-ups (none, then proper prefixes of its certified plan) whose commit fails, found on
    /// a host-free core; nil when none does.
    static func failingSetUp() throws -> [CrystalQuarryAction]? {
        let plan: [CrystalQuarryAction] = try CrystalQuarryTest.certifiedPlan(1)
        for length in 0..<plan.count {
            let setUp: [CrystalQuarryAction] = Array(plan.prefix(length))
            var core: Core = try Core.opening(number: 1)
            var accepted: Bool = true
            let actions: [CrystalQuarryAction] = setUp + [.commit]
            for action in actions where accepted {
                let issued: ExperienceAction = CrystalQuarryTest.experienceAction(action, level: core.play.level)
                let result: ActionResult = core.apply(issued)
                if result != .accepted { accepted = false }
            }
            if accepted && core.play.stage == .failed { return setUp }
        }
        return nil
    }
}

/// The teaching and progression tests of Crystal Quarry's presenter and panel.
@MainActor
@Suite(.serialized) struct CrystalQuarryTeachingTests {
    /// The helpers.
    typealias Teaching = CrystalQuarryTeaching
    /// The adapter.
    typealias Core = CrystalQuarryExperienceCore
    /// The tutorial step.
    typealias Step = CrystalQuarryTutorialStep

    /// Level 1 opens with the tutorial's `cleave` instruction, which the panel and the description name; the first
    /// accepted split or lift advances it to `lift`, the second to `recover`; Dismiss hides it and leaves the digest
    /// alone (FR-R02G2405-001, SC-R02G2405-001).
    @Test func levelOneTutorialShownAdvancedAndDismissed() async throws {
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await Teaching.open(session, number: 1)
        let presenter: CrystalQuarryPresenter = shell.presenter
        let opening: Core = try Teaching.core(shell)
        #expect(opening.levelNumber == 1)
        #expect(opening.tutorial == .cleave)
        #expect(opening.play.stage == .playing)
        let first: String = Step.cleave.text
        #expect(first.hasPrefix("Cleave the rock: choose a cleavage plane"), "\(first)")
        #expect(first != CrystalQuarryPresenter.tutorial, "the step text replaces the single sentence")
        #expect(presenter.mirror.tutorialText == first, "\(presenter.mirror.tutorialText ?? "nil")")
        #expect(presenter.mirror.hintLevel == 0)
        #expect(presenter.mirror.hintText == nil)
        #expect(presenter.mirror.explanation == nil)
        let text: String = try Teaching.describe(shell)
        #expect(text.hasPrefix("Crystal Quarry level 1. "), "\(text)")
        #expect(text.contains("Tutorial: " + first + "."), "\(text)")

        // The certified plan's selects never move the step; its first split or lift moves `cleave` to `lift`, the
        // second `lift` to `recover`.
        let plan: [CrystalQuarryAction] = try CrystalQuarryTest.certifiedPlan(1)
        var spent: Int = 0
        let wanted: [Step] = [.cleave, .lift, .recover]
        for action in plan where spent < 2 {
            let result: ActionResult = try Teaching.send(action, shell)
            #expect(result == .accepted, "\(action): \(result.code)")
            if Step.advances(action) { spent += 1 }
            let step: Step = try Teaching.core(shell).tutorial
            #expect(step == wanted[spent], "after \(action): \(step)")
            #expect(presenter.mirror.tutorialText == wanted[spent].text,
                    "\(presenter.mirror.tutorialText ?? "nil")")
        }
        #expect(spent == 2, "level 1's certified plan has two planning moves")
        let recoverText: String = try Teaching.describe(shell)
        #expect(recoverText.contains("Tutorial: " + Step.recover.text), "\(recoverText)")

        // Dismiss hides the tutorial; the digest stays (the tutorial step is never in it).
        let digest: String = try CrystalQuarryTest.digest(shell)
        let dismissed: ActionResult = presenter.dismissTutorial(port: shell.port)
        #expect(dismissed == .accepted, "\(dismissed.code)")
        let dismissedText: String = try Teaching.describe(shell)
        #expect(try Teaching.core(shell).tutorial == .done)
        #expect(presenter.mirror.tutorialText == nil)
        #expect(!dismissedText.contains("Tutorial: "), "\(dismissedText)")
        #expect(try CrystalQuarryTest.digest(shell) == digest, "the tutorial step is not in the digest")
    }

    /// Hint presses show the searching text, then levels 1, 2, 3 whose texts equal the hint engine's (level 1 names
    /// the kind of step, level 2 adds where); hints leave the state alone, and a change of the play — a select
    /// included — hides the hint so the next press shows level 1 again (FR-R02G2405-002, SC-R02G2405-002).
    @Test func hintLevelsInTurnThenResetByAPlayChange() async throws {
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await Teaching.open(session, number: 1)
        let presenter: CrystalQuarryPresenter = shell.presenter
        let opening: Core = try Teaching.core(shell)
        let expected: [String?] = Teaching.expectedTexts(opening)
        let kindText: String = try #require(expected[0], "level 1's opening has a hint")
        #expect(Teaching.kindTexts.contains(kindText), "\(kindText)")
        let whereText: String = try #require(expected[1], "level 1's opening has a level-2 hint")
        #expect(whereText != kindText, "level 2 adds where: \(whereText)")
        let exactText: String = try #require(expected[2], "level 1's opening has a level-3 hint")
        #expect(exactText != whereText, "level 3 names the exact step: \(exactText)")
        let digest: String = try CrystalQuarryTest.digest(shell)

        // The first press starts the search off the main actor and reads the searching text meanwhile.
        presenter.showHint()
        #expect(presenter.hintSearch != nil, "the search runs off the main actor")
        #expect(presenter.mirror.hintLevel == 1)
        #expect(presenter.mirror.hintText == CrystalQuarryPresenter.searchingText)
        let finished: Bool = try await Teaching.awaitSearch(presenter)
        #expect(finished, "the hint search finishes within 10 s")
        for hintLevel in 1...3 {
            if hintLevel > 1 { try await Teaching.pressHint(presenter) }
            let want: String = try #require(expected[hintLevel - 1], "level 1's opening has hint \(hintLevel)")
            #expect(presenter.mirror.hintLevel == hintLevel)
            #expect(presenter.mirror.hintText == want, "\(presenter.mirror.hintText ?? "nil")")
            let text: String = try Teaching.describe(shell)
            #expect(text.contains("Hint \(hintLevel) of 3: " + want), "\(text)")
            #expect(try CrystalQuarryTest.digest(shell) == digest, "hint \(hintLevel) leaves the state alone")
        }
        // A fourth press stays at level 3.
        try await Teaching.pressHint(presenter)
        #expect(presenter.mirror.hintLevel == 3)

        // A select of another plane changes the play (it spends nothing): the hint is hidden on the next describe.
        let planes: Int = opening.play.level.planes.count
        let selected: Int = opening.play.level.planes.firstIndex(of: opening.play.selected) ?? 0
        if planes > 1 {
            let other: CrystalQuarryPlane = opening.play.level.planes[(selected + 1) % planes]
            let moved: ActionResult = try Teaching.send(.select(other), shell)
            #expect(moved == .accepted, "\(moved.code)")
            #expect(presenter.mirror.hintLevel == 0, "a select hides the hint")
            #expect(presenter.mirror.hintText == nil)
            #expect(presenter.hintSearch == nil)
            try await Teaching.pressHint(presenter)
            #expect(presenter.mirror.hintLevel == 1, "the next press starts at level 1")
            let wantSelected: String? = Teaching.expectedTexts(try Teaching.core(shell))[0]
            #expect(presenter.mirror.hintText == wantSelected, "\(presenter.mirror.hintText ?? "nil")")
            let back: ActionResult = try Teaching.send(.select(opening.play.selected), shell)
            #expect(back == .accepted, "\(back.code)")
        }

        // Following the level-3 hint changes the play: the hint is hidden on the next describe.
        try await Teaching.pressHint(presenter)
        let current: Core = try Teaching.core(shell)
        let hint: CrystalQuarryHint = try #require(Teaching.hint(current, level: 3))
        #expect(Teaching.planningKinds.contains(hint.kind), "\(hint.kind)")
        let action: CrystalQuarryAction = try #require(hint.action)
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
    }

    /// A search started before a change of the play never owns the hint: the change hides it and drops the search,
    /// and the next press searches the new play and shows its level-1 hint (FR-R02G2405-002, 009).
    @Test func staleSearchNeverOwnsTheHint() async throws {
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await Teaching.open(session, number: 1)
        let presenter: CrystalQuarryPresenter = shell.presenter
        let opening: Core = try Teaching.core(shell)
        let first: CrystalQuarryAction = try #require(try CrystalQuarryTest.certifiedPlan(1).first)

        presenter.showHint()
        let generation: Int = presenter.hintGeneration
        #expect(presenter.mirror.hintText == CrystalQuarryPresenter.searchingText)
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
    /// has no hint (FR-R02G2405-001, 002, 004; SC-R02G2405-002, 004).
    @Test func followingLevelThreeHintsWinsWithThreeStars() async throws {
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await Teaching.open(session, number: 1)
        let presenter: CrystalQuarryPresenter = shell.presenter
        #expect(presenter.mirror.starsLabel == "Best: not won yet")
        #expect(presenter.mirror.bestStars == 0)
        var spent: Int = 0
        var committed: Bool = false
        for _ in 0..<Teaching.followLimit {
            let core: Core = try Teaching.core(shell)
            guard core.play.stage == .playing else { break }
            let direct: CrystalQuarryHint = try #require(Teaching.hint(core, level: 3))
            for _ in 0..<3 { try await Teaching.pressHint(presenter) }
            #expect(presenter.mirror.hintLevel == 3)
            #expect(presenter.mirror.hintText == direct.text, "\(presenter.mirror.hintText ?? "nil")")
            let action: CrystalQuarryAction = try #require(direct.action, "\(direct.text)")
            if direct.kind == .commit {
                #expect(direct.text == CrystalQuarryHint.commitText)
                committed = true
            } else {
                #expect(Teaching.planningKinds.contains(direct.kind), "\(direct.text)")
                if Step.advances(action) { spent += 1 }
            }
            let result: ActionResult = try Teaching.send(action, shell)
            #expect(result == .accepted, "\(direct.text): \(result.code)")
            guard result == .accepted else { break }
        }
        let won: Core = try Teaching.core(shell)
        #expect(committed, "the hints end with the commit")
        #expect(won.play.stage == .won, "\(won.play.stage)")
        #expect(spent <= won.certifiedMoves.count, "\(spent) actions spent, certified \(won.certifiedMoves.count)")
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
        #expect(presenter.mirror.hintText == CrystalQuarryPresenter.noHintText)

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
        #expect(presenter.mirror.tutorialText == Step.cleave.text, "level 2 carries the tutorial")
    }

    /// A failing commit at level 1: the panel's explanation equals `CrystalQuarryFailureExplanation(play:)`'s text and
    /// replaces the short failure line in the panel (the short words stay the status line), the description names it,
    /// and the failed play's hint is the undo-or-retry advice (FR-R02G2405-003, 010; SC-R02G2405-003).
    @Test func failedCommitShowsTheExplanation() async throws {
        let setUp: [CrystalQuarryAction] = try #require(try Teaching.failingSetUp(),
                                                        "a set-up of level 1 whose commit fails")
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await Teaching.open(session, number: 1)
        let presenter: CrystalQuarryPresenter = shell.presenter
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
        let want: String = try #require(CrystalQuarryFailureExplanation(play: failed.play)?.text)
        #expect(CrystalQuarryFailureExplanation.advice == "Undo the last action or retry the level.")
        #expect(want.hasSuffix(" " + CrystalQuarryFailureExplanation.advice), "\(want)")
        #expect(presenter.mirror.explanation == want, "\(presenter.mirror.explanation ?? "nil")")
        let short: String = try #require(presenter.mirror.failureText, "the short failure words stay the status line")
        #expect(short == CrystalQuarryMirror.failureText(failed.play.failure, level: failed.play.level))
        #expect(presenter.mirror.status == "Failed: " + short)
        #expect(want == short + " " + CrystalQuarryFailureExplanation.advice, "\(want)")
        let text: String = try Teaching.describe(shell)
        #expect(text.contains(want), "\(text)")
        #expect(presenter.mirror.tutorialText == nil, "a failed commit ends the tutorial")

        try await Teaching.pressHint(presenter)
        #expect(presenter.mirror.hintLevel == 1)
        #expect(presenter.mirror.hintText == CrystalQuarryHint.failedText)
    }

    /// Level 1 is band 1 and level 41 band 3; the goal line is "Win in at most k actions for 3 stars" with the
    /// certified length ("1 action" in the singular); the stars line reads "Best: not won yet"; the description
    /// includes the mode, band, goal and stars sentences (FR-R02G2405-004, SC-R02G2405-004).
    @Test func bandGoalAndStarsLines() async throws {
        #expect(CrystalQuarryMirror.goalText(certified: 1) == "Win in at most 1 action for 3 stars")
        #expect(CrystalQuarryMirror.goalText(certified: 4) == "Win in at most 4 actions for 3 stars")
        let numbers: [Int] = [1, 41]
        let bands: [String] = ["Band 1 of 5", "Band 3 of 5"]
        let lengths: [Int] = [2, 3]
        let goals: [String] = ["Win in at most 2 actions for 3 stars", "Win in at most 3 actions for 3 stars"]
        for index in numbers.indices {
            let number: Int = numbers[index]
            let session = ExperienceSession()
            defer { session.close() }
            let shell = try await Teaching.open(session, number: number)
            let core: Core = try Teaching.core(shell)
            let mirror: CrystalQuarryMirror = shell.presenter.mirror
            #expect(core.levelNumber == number)
            #expect(mirror.band == CrystalQuarryProgress.band(of: number))
            #expect(mirror.bandLabel == bands[index], "level \(number): \(mirror.bandLabel)")
            #expect(core.certifiedMoves.count == lengths[index], "the certified lengths are 2 and 3 in bands 1, 3")
            let goal: String = CrystalQuarryMirror.goalText(certified: core.certifiedMoves.count)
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

    /// Practice replays the current level with the budget raised to 24; Daily of 2027-01-01 opens its daily level 96
    /// in daily mode (locked in the campaign, still playable); Campaign returns to the campaign's frontier
    /// (FR-R02G2405-005, 006; SC-R02G2405-004).
    @Test func modeButtonsPracticeDailyCampaign() async throws {
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await Teaching.open(session, number: 1)
        let presenter: CrystalQuarryPresenter = shell.presenter
        #expect(presenter.mirror.modeLabel == "Mode: campaign")
        #expect(try Teaching.core(shell).progress.frontier == 1)
        let campaignBudget: Int = try Core.level(number: 1).budget
        #expect(campaignBudget < Teaching.practiceBudget)

        let practice: ActionResult = presenter.playPractice(port: shell.port)
        #expect(practice == .accepted, "\(practice.code)")
        let practisedText: String = try Teaching.describe(shell)
        let practised: Core = try Teaching.core(shell)
        #expect(practised.levelNumber == 1)
        #expect(practised.mode == .practice)
        #expect(CrystalQuarryMode.practiceBudget == Teaching.practiceBudget)
        #expect(practised.play.level.budget == Teaching.practiceBudget)
        #expect(practised.play.actionsLeft == Teaching.practiceBudget)
        #expect(presenter.mirror.budget == Teaching.practiceBudget)
        #expect(presenter.mirror.modeLabel == "Mode: practice")
        #expect(practisedText.contains("Mode: practice."), "\(practisedText)")

        let date: DateComponents = Teaching.dailyDate
        let dailyNumber: Int? = CrystalQuarryProgress.dailyLevel(year: date.year ?? 0, month: date.month ?? 0,
                                                                 day: date.day ?? 0)
        #expect(dailyNumber == Teaching.dailyNumber)
        #expect(CrystalQuarryPresenter.dateValues(date) == [2027, 1, 1])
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
        #expect(presenter.mirror.tutorialText == nil, "level 96 carries no tutorial")
        #expect(dailyText.hasPrefix("Crystal Quarry level \(Teaching.dailyNumber). "), "\(dailyText)")
        #expect(dailyText.contains("Mode: daily."), "\(dailyText)")
        #expect(dailyText.contains(Teaching.dailyBand + "."), "\(dailyText)")

        let campaign: ActionResult = presenter.playCampaign(port: shell.port)
        #expect(campaign == .accepted, "\(campaign.code)")
        _ = try Teaching.describe(shell)
        let back: Core = try Teaching.core(shell)
        #expect(back.mode == .campaign)
        #expect(back.levelNumber == 1, "level 96 is not open, so Campaign goes to the frontier")
        #expect(back.play.level.budget == campaignBudget)
        #expect(presenter.mirror.modeLabel == "Mode: campaign")
        #expect(presenter.mirror.message == nil)
        #expect(presenter.refusalLog.isEmpty)
    }

    /// The local date the Daily button sends is today's Gregorian year, month and day (the presenter reads the clock;
    /// the core never does), and the adapter accepts it (FR-R02G2405-005).
    @Test func dailyButtonSendsTodaysLocalDate() async throws {
        let today: DateComponents = CrystalQuarryPresenter.today()
        let values: [Double] = CrystalQuarryPresenter.dateValues(today)
        #expect(values.count == 3)
        let year: Int = today.year ?? 0
        let month: Int = today.month ?? 0
        let day: Int = today.day ?? 0
        #expect(values == [Double(year), Double(month), Double(day)])
        let want: Int = try #require(CrystalQuarryProgress.dailyLevel(year: year, month: month, day: day),
                                     "today is a valid date")
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await Teaching.open(session, number: 1)
        let sent: ActionResult = shell.presenter.playDaily(port: shell.port)
        _ = try Teaching.describe(shell)
        #expect(sent == .accepted, "\(sent.code)")
        // The day can roll over between the reads only at midnight: the level is today's before or after the send.
        let later: DateComponents = CrystalQuarryPresenter.today()
        let wantLater: Int? = CrystalQuarryProgress.dailyLevel(year: later.year ?? 0, month: later.month ?? 0,
                                                               day: later.day ?? 0)
        let core: Core = try Teaching.core(shell)
        #expect(core.levelNumber == want || core.levelNumber == wantLater, "\(core.levelNumber)")
        #expect(core.mode == .daily(level: core.levelNumber))
        #expect(shell.presenter.mirror.levelNumber == core.levelNumber)
        #expect(shell.presenter.mirror.modeLabel == "Mode: daily")
    }

    /// Selecting a locked level (the level picker's Play level) is refused in words, logged by code with the level
    /// number and changes nothing; "Level -" and "Level +" stay within the open levels (FR-R02G2405-004, 009).
    @Test func lockedLevelRefusedInWords() async throws {
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await Teaching.open(session, number: 1)
        let presenter: CrystalQuarryPresenter = shell.presenter
        let before: Core = try Teaching.core(shell)
        #expect(before.progress.frontier == 1)
        #expect(presenter.mirror.frontier == 1)
        #expect(presenter.mirror.pickedLevel == 1)
        presenter.mirror.movePicked(1)
        #expect(presenter.mirror.pickedLevel == 1, "Level + stops at the frontier")
        presenter.mirror.movePicked(-1)
        #expect(presenter.mirror.pickedLevel == 1, "Level - stops at level 1")
        #expect(presenter.mirror.levelLabel(1) == "Level 1, band 1")
        let digest: String = try CrystalQuarryTest.digest(shell)
        let locked: ActionResult = presenter.selectLevel(2, port: shell.port)
        _ = try Teaching.describe(shell)
        let code: String = CrystalQuarryMirror.lockedCode
        #expect(code == "r02-g24.locked")
        #expect(Teaching.isRefusal(locked, code), "\(locked.code)")
        let message: String = Teaching.refusalMessage(code)
        #expect(message == "That level is not open yet, or there is no next open level.")
        #expect(presenter.mirror.message == message, "\(presenter.mirror.message ?? "nil")")
        #expect(presenter.refusalLog.last == CrystalQuarryRefusalEntry(code: code, levelNumber: 1))
        let text: String = try Teaching.describe(shell)
        #expect(text.contains(message), "\(text)")
        #expect(try Teaching.core(shell) == before, "a refused pick changes nothing")
        #expect(try CrystalQuarryTest.digest(shell) == digest)
        #expect(presenter.mirror.levelNumber == 1)
    }

    /// Next level on the last open level (level 1, nothing won) is refused as locked, in words, and changes nothing
    /// (FR-R02G2405-004, 009).
    @Test func nextLevelOnTheLastOpenLevelRefusedInWords() async throws {
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await Teaching.open(session, number: 1)
        let presenter: CrystalQuarryPresenter = shell.presenter
        let before: Core = try Teaching.core(shell)
        #expect(before.progress.nextOpen(after: 1) == nil)
        let digest: String = try CrystalQuarryTest.digest(shell)
        let refused: ActionResult = presenter.send("level.next", [], port: shell.port)
        _ = try Teaching.describe(shell)
        let code: String = CrystalQuarryMirror.lockedCode
        #expect(Teaching.isRefusal(refused, code), "\(refused.code)")
        let message: String = try #require(presenter.mirror.message)
        #expect(message == Teaching.refusalMessage(code))
        #expect(message.contains("not open yet"), "\(message)")
        #expect(presenter.refusalLog.last == CrystalQuarryRefusalEntry(code: code, levelNumber: 1))
        #expect(try Teaching.core(shell) == before, "a refused next level changes nothing")
        #expect(try CrystalQuarryTest.digest(shell) == digest)
        #expect(presenter.mirror.levelNumber == 1)
    }

    /// An impossible date (2027-02-29) is refused in words, logged by code and changes nothing (FR-R02G2405-005, 009).
    @Test func impossibleDateRefusedInWords() async throws {
        let session = ExperienceSession()
        defer { session.close() }
        let shell = try await Teaching.open(session, number: 1)
        let presenter: CrystalQuarryPresenter = shell.presenter
        let before: Core = try Teaching.core(shell)
        let digest: String = try CrystalQuarryTest.digest(shell)
        let refused: ActionResult = presenter.playDaily(port: shell.port, date: Teaching.impossibleDate)
        _ = try Teaching.describe(shell)
        let code: String = CrystalQuarryMirror.dateCode
        #expect(code == "r02-g24.date")
        #expect(Teaching.isRefusal(refused, code), "\(refused.code)")
        let message: String = Teaching.refusalMessage(code)
        #expect(message == "That date cannot be used.")
        #expect(presenter.mirror.message == message, "\(presenter.mirror.message ?? "nil")")
        #expect(presenter.refusalLog.last == CrystalQuarryRefusalEntry(code: code, levelNumber: 1))
        #expect(try Teaching.core(shell) == before, "a refused date changes nothing")
        #expect(try CrystalQuarryTest.digest(shell) == digest)
        #expect(presenter.mirror.modeLabel == "Mode: campaign")
    }

    /// The panel names the teaching and progression controls once each (Buttons, never a segmented picker or a
    /// stepper), and the feature 534 names stay (FR-R02G2405-008).
    @Test func panelListsTheTeachingIdentifiersOnce() {
        let names: [String] = CrystalQuarryControls.identifierNames
        #expect(Set(names).count == names.count, "every identifier name is listed once")
        for name in Teaching.teachingIdentifiers {
            #expect(names.contains(name), "\(name)")
        }
        let kept: [String] = ["tutorial", "failure", "message", "preview", "inspect-cursor", "inspect-none", "split",
                              "lift", "commit", "reset-view"]
        for name in kept {
            #expect(names.contains(name), "\(name)")
        }
    }
}
#endif
