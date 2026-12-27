// PuzzleSessionTests — feature R03-G04-08 T-R03G0408-031 (agent L) (convergence; research D1; contract
// specs/r03-g04-08-persistence-privacy-and-offline-pai/contracts/persistence.md). The shared state and rules of a
// round-three level puzzle's experience core (`PuzzleSession`), lifted from Prism Symphony's core, over the test-only
// `AdderGame` of `PuzzleSaveTests` (levels "ad-001" … "ad-003", code prefix "tt-g08").
// - Opening: level 1 at its start, a fresh progress, no kept solution, standard settings; nil without a level 1.
// - A play move is traced and resets the hint ladder; a solving commit records the solve unaided and keeps the traced
//   solution; a play aided by three hints records an aided solve; a tie keeps the old solution, fewer moves replace
//   it; a failing commit gives "level-failed".
// - Refusals: level.open of a locked level "tt-g08.locked"; level.open, hint.next and a play move while watching
//   "tt-g08.watching"; watch.start without a kept solution, watch.step and watch.stop when not watching
//   "tt-g08.no-solution"; a step past the end "tt-g08.watch-end"; the play's own refusal "tt-g08.<reason>", also
//   while watching. Every refusal leaves the save, the digest, the hint level and the watching position unchanged.
// - Settings are allowed while watching; watch.stop returns to the play left; an unknown control gives nil.
// - The digest ignores the settings, the hint level, the watching state and the dropped count, not the aided flag.
// - `restore(payload:)` of `save.encoded()` gives the same save and digest; a bad kept solution is dropped and counted.
// - R03-G16-08 T-R03G1608-004, the guide records over `GuideGame` (the adder game with cards at "ad-001" and "ad-003"
//   and 3 tutorial steps): `guide.card` adds the open card level once and only with the tutorial on; `guide.step` only
//   grows; both are "tt-g08.watching" while watching and leave the ladder, the trace, the aided flag and the moves.
// Explicit types, plain loops; no clock, no random source.
import Foundation
import Testing
import VisualCoreExperience
import VisualCorePersistence
import VisualCoreSimulation

@Suite struct PuzzleSessionTests {
    fileprivate typealias Session = PuzzleSession<AdderGame>
    fileprivate typealias Progress = AdderFixture.Progress
    fileprivate typealias Solution = AdderFixture.Solution

    // MARK: Helpers

    /// The opening session of the standard catalog.
    fileprivate static func opening() throws -> Session {
        try #require(Session.opening(catalog: AdderCatalog.standard))
    }

    /// Applies the play action `move`.
    fileprivate static func play(_ session: inout Session, _ move: AdderAction) -> ActionResult? {
        session.apply(control: "play.add", values: [], move: move)
    }

    /// Applies the non-play control `control` with `values`.
    fileprivate static func control(_ session: inout Session, _ control: String, _ values: [Int]) -> ActionResult? {
        session.apply(control: control, values: values, move: nil)
    }

    /// The rule refusal with `code`.
    static func refused(_ code: String) -> ActionResult {
        ActionResult.rejected(.rule(code: code))
    }

    /// The session digest under a fixed builder and domain.
    fileprivate static func digest(_ session: Session) -> StateDigest {
        var builder: DigestBuilder = DigestBuilder(domain: "tt-session")
        session.writeDigest(domain: "tt-g08", into: &builder)
        return builder.finish()
    }

    /// "ad-001" solved by adding 1 and 2 (three actions, two moves); still on "ad-001".
    fileprivate static func firstSolved() throws -> Session {
        var session: Session = try opening()
        let moves: [AdderAction] = [.add(amount: 1, tick: 1), .add(amount: 2, tick: 2), .commit(tick: 3)]
        for move in moves {
            let result: ActionResult? = play(&session, move)
            #expect(result == ActionResult.accepted)
        }
        return session
    }

    /// ``firstSolved()``, then "ad-002" opened and 2 added (value 2, one move, tick 1).
    fileprivate static func secondStarted() throws -> Session {
        var session: Session = try firstSolved()
        let opened: ActionResult? = control(&session, "level.open", [2])
        #expect(opened == ActionResult.accepted)
        let added: ActionResult? = play(&session, .add(amount: 2, tick: 1))
        #expect(added == ActionResult.accepted)
        return session
    }

    /// One refusal case: a control (or a play move) and the code it must give.
    fileprivate struct RefusalCase {
        let control: String
        let values: [Int]
        let move: AdderAction?
        let code: String
    }

    /// Applies `refusal` to a copy of `session` and checks its code and that nothing changed.
    fileprivate static func expectUnchanged(_ session: Session, _ refusal: RefusalCase) {
        var copy: Session = session
        let result: ActionResult? = copy.apply(control: refusal.control, values: refusal.values, move: refusal.move)
        #expect(result == refused(refusal.code), "\(refusal.control) should give \(refusal.code)")
        #expect(copy.save == session.save)
        #expect(digest(copy) == digest(session))
        #expect(copy.hintLevel == session.hintLevel)
        #expect(copy.aided == session.aided)
        #expect(copy.trace == session.trace)
        #expect(copy.watchPosition?.step == session.watchPosition?.step)
        #expect(copy.watchPosition?.count == session.watchPosition?.count)
    }

    // MARK: Opening

    @Test func openingStartsLevelOneFresh() throws {
        let session: Session = try PuzzleSessionTests.opening()
        #expect(session.levelID == "ad-001")
        #expect(session.progress == Progress.fresh)
        #expect(session.kept.isEmpty)
        #expect(session.settings == GuideSettings.standard)
        #expect(session.aided == false)
        #expect(session.hintLevel == 0)
        #expect(session.dropped == 0)
        #expect(session.watchPosition == nil)
        #expect(session.watchText == nil)
        #expect(session.outcome == nil)
        #expect(session.playState == AdderState(level: "ad-001", value: 0, moves: 0, tick: 0, status: .playing))
        #expect(session.trace == ActionTrace<AdderAction>())
    }

    @Test func openingWithoutLevelOneIsNil() {
        let session: Session? = Session.opening(catalog: AdderCatalog.empty)
        #expect(session == nil)
    }

    // MARK: Play

    @Test func aPlayMoveIsTracedAndResetsTheHintLadder() throws {
        var session: Session = try PuzzleSessionTests.opening()
        let hinted: ActionResult? = PuzzleSessionTests.control(&session, "hint.next", [])
        #expect(hinted == ActionResult.accepted)
        #expect(session.hintLevel == 1)
        let moved: ActionResult? = PuzzleSessionTests.play(&session, .add(amount: 1, tick: 1))
        #expect(moved == ActionResult.accepted)
        #expect(session.hintLevel == 0)
        #expect(session.aided == false)
        #expect(session.playState == AdderState(level: "ad-001", value: 1, moves: 1, tick: 1, status: .playing))
        var expected: ActionTrace<AdderAction> = ActionTrace<AdderAction>()
        expected.record(.add(amount: 1, tick: 1))
        #expect(session.trace == expected)
    }

    @Test func aSolvingCommitRecordsAnUnaidedSolveAndKeepsTheSolution() throws {
        let session: Session = try PuzzleSessionTests.firstSolved()
        #expect(session.progress.solved == ["ad-001"])
        #expect(session.progress.unaided == ["ad-001"])
        let solution: Solution = AdderFixture.solution("ad-001", amounts: [1, 2], moves: 2)
        #expect(session.kept == [solution])
        #expect(session.keptSolution(level: "ad-001") == solution)
        #expect(session.keptSolution(level: "ad-002") == nil)
        #expect(session.outcome?.code == "level-solved")
    }

    @Test func aPlayAidedByThreeHintsRecordsAnAidedSolve() throws {
        var session: Session = try PuzzleSessionTests.opening()
        for _ in 0..<3 {
            let hinted: ActionResult? = PuzzleSessionTests.control(&session, "hint.next", [])
            #expect(hinted == ActionResult.accepted)
        }
        #expect(session.hintLevel == 3)
        #expect(session.aided == true)
        let moved: ActionResult? = PuzzleSessionTests.play(&session, .add(amount: 3, tick: 1))
        #expect(moved == ActionResult.accepted)
        #expect(session.hintLevel == 0)
        #expect(session.aided == true)
        let committed: ActionResult? = PuzzleSessionTests.play(&session, .commit(tick: 2))
        #expect(committed == ActionResult.accepted)
        #expect(session.progress.solved == ["ad-001"])
        #expect(session.progress.unaided.isEmpty)
        #expect(session.kept == [AdderFixture.solution("ad-001", amounts: [3], moves: 1)])
    }

    @Test func aTieKeepsTheOldSolutionAndFewerMovesReplaceIt() throws {
        var session: Session = try PuzzleSessionTests.firstSolved()
        let first: Solution = AdderFixture.solution("ad-001", amounts: [1, 2], moves: 2)
        let reopened: ActionResult? = PuzzleSessionTests.control(&session, "level.open", [1])
        #expect(reopened == ActionResult.accepted)
        #expect(session.progress.last == "ad-001")
        let tie: [AdderAction] = [.add(amount: 2, tick: 1), .add(amount: 1, tick: 2), .commit(tick: 3)]
        for move in tie {
            let result: ActionResult? = PuzzleSessionTests.play(&session, move)
            #expect(result == ActionResult.accepted)
        }
        #expect(session.kept == [first])
        let again: ActionResult? = PuzzleSessionTests.control(&session, "level.open", [1])
        #expect(again == ActionResult.accepted)
        let shorter: [AdderAction] = [.add(amount: 3, tick: 1), .commit(tick: 2)]
        for move in shorter {
            let result: ActionResult? = PuzzleSessionTests.play(&session, move)
            #expect(result == ActionResult.accepted)
        }
        #expect(session.kept == [AdderFixture.solution("ad-001", amounts: [3], moves: 1)])
    }

    @Test func aFailingCommitGivesLevelFailedAndRecordsNothing() throws {
        var session: Session = try PuzzleSessionTests.opening()
        let moves: [AdderAction] = [.add(amount: 1, tick: 1), .add(amount: 1, tick: 2), .add(amount: 2, tick: 3),
                                    .commit(tick: 4)]
        for move in moves {
            let result: ActionResult? = PuzzleSessionTests.play(&session, move)
            #expect(result == ActionResult.accepted)
        }
        #expect(session.outcome?.code == "level-failed")
        #expect(session.progress.solved.isEmpty)
        #expect(session.kept.isEmpty)
    }

    @Test func levelOpenStartsAFreshUnaidedPlay() throws {
        var session: Session = try PuzzleSessionTests.firstSolved()
        for _ in 0..<3 {
            let hinted: ActionResult? = PuzzleSessionTests.control(&session, "hint.next", [])
            #expect(hinted == ActionResult.accepted)
        }
        let opened: ActionResult? = PuzzleSessionTests.control(&session, "level.open", [2])
        #expect(opened == ActionResult.accepted)
        #expect(session.levelID == "ad-002")
        #expect(session.progress.last == "ad-002")
        #expect(session.aided == false)
        #expect(session.hintLevel == 0)
        #expect(session.trace == ActionTrace<AdderAction>())
        #expect(session.playState == AdderState(level: "ad-002", value: 0, moves: 0, tick: 0, status: .playing))
    }

    // MARK: Refusals

    @Test func refusalsWhileNotWatchingChangeNothing() throws {
        let session: Session = try PuzzleSessionTests.secondStarted()
        let cases: [RefusalCase] = [
            RefusalCase(control: "level.open", values: [3], move: nil, code: "tt-g08.locked"),
            RefusalCase(control: "level.open", values: [7], move: nil, code: "tt-g08.locked"),
            RefusalCase(control: "watch.start", values: [2], move: nil, code: "tt-g08.no-solution"),
            RefusalCase(control: "watch.step", values: [], move: nil, code: "tt-g08.no-solution"),
            RefusalCase(control: "watch.stop", values: [], move: nil, code: "tt-g08.no-solution"),
            RefusalCase(control: "play.add", values: [], move: .add(amount: 1, tick: 5), code: "tt-g08.staleTick"),
            RefusalCase(control: "play.add", values: [], move: .add(amount: 0, tick: 2), code: "tt-g08.badAmount"),
            RefusalCase(control: "play.undo", values: [], move: .undo(tick: 2), code: "tt-g08.noHistory"),
        ]
        for refusal in cases {
            PuzzleSessionTests.expectUnchanged(session, refusal)
        }
    }

    @Test func aLockedLevelIsRefusedOnTheOpeningSession() throws {
        let session: Session = try PuzzleSessionTests.opening()
        let locked: RefusalCase = RefusalCase(control: "level.open", values: [2], move: nil, code: "tt-g08.locked")
        PuzzleSessionTests.expectUnchanged(session, locked)
    }

    @Test func refusalsWhileWatchingChangeNothing() throws {
        var session: Session = try PuzzleSessionTests.secondStarted()
        let started: ActionResult? = PuzzleSessionTests.control(&session, "watch.start", [1])
        #expect(started == ActionResult.accepted)
        let cases: [RefusalCase] = [
            RefusalCase(control: "level.open", values: [1], move: nil, code: "tt-g08.watching"),
            RefusalCase(control: "hint.next", values: [], move: nil, code: "tt-g08.watching"),
            RefusalCase(control: "play.add", values: [], move: .add(amount: 1, tick: 2), code: "tt-g08.watching"),
            RefusalCase(control: "play.commit", values: [], move: .commit(tick: 2), code: "tt-g08.watching"),
            RefusalCase(control: "watch.start", values: [2], move: nil, code: "tt-g08.no-solution"),
        ]
        for refusal in cases {
            PuzzleSessionTests.expectUnchanged(session, refusal)
        }
    }

    @Test func thePlaysOwnRefusalWhileWatchingKeepsItsReason() {
        let level: AdderLevel = AdderLevel(id: "ad-001", target: 3, budget: 3)
        var actions: [AdderAction] = []
        actions.append(.add(amount: 3, tick: 5))
        actions.append(.commit(tick: 6))
        let stale: Solution = Solution(level: "ad-001", actions: actions, moves: 1)
        var session: Session = Session(catalog: AdderCatalog.standard, levelID: "ad-001",
                                       play: AdderGame.freshPlay(level), aided: false, progress: Progress.fresh,
                                       kept: [stale], settings: GuideSettings.standard, dropped: 0)
        let started: ActionResult? = PuzzleSessionTests.control(&session, "watch.start", [1])
        #expect(started == ActionResult.accepted)
        let step: RefusalCase = RefusalCase(control: "watch.step", values: [], move: nil, code: "tt-g08.staleTick")
        PuzzleSessionTests.expectUnchanged(session, step)
    }

    @Test func anUnknownControlGivesNil() throws {
        var session: Session = try PuzzleSessionTests.opening()
        let before: StateDigest = PuzzleSessionTests.digest(session)
        let unknown: ActionResult? = PuzzleSessionTests.control(&session, "play.fly", [])
        #expect(unknown == nil)
        let valued: ActionResult? = PuzzleSessionTests.control(&session, "settings.volume", [1])
        #expect(valued == nil)
        #expect(PuzzleSessionTests.digest(session) == before)
        #expect(session.settings == GuideSettings.standard)
    }

    // MARK: Watching

    @Test func watchingStepsToTheEndThenRefusesWatchEnd() throws {
        var session: Session = try PuzzleSessionTests.firstSolved()
        let started: ActionResult? = PuzzleSessionTests.control(&session, "watch.start", [1])
        #expect(started == ActionResult.accepted)
        #expect(session.watchPosition?.step == 0)
        #expect(session.watchPosition?.count == 3)
        #expect(session.watchText == "Step 0 of 3")
        for index in 1...3 {
            let stepped: ActionResult? = PuzzleSessionTests.control(&session, "watch.step", [])
            #expect(stepped == ActionResult.accepted)
            #expect(session.watchPosition?.step == index)
        }
        #expect(session.watchText == "Step 3 of 3")
        let end: RefusalCase = RefusalCase(control: "watch.step", values: [], move: nil, code: "tt-g08.watch-end")
        PuzzleSessionTests.expectUnchanged(session, end)
    }

    @Test func settingsAreAllowedWhileWatching() throws {
        var session: Session = try PuzzleSessionTests.firstSolved()
        let started: ActionResult? = PuzzleSessionTests.control(&session, "watch.start", [1])
        #expect(started == ActionResult.accepted)
        let tutorial: ActionResult? = PuzzleSessionTests.control(&session, "settings.tutorial", [0])
        #expect(tutorial == ActionResult.accepted)
        #expect(session.settings.tutorial == false)
        let clues: ActionResult? = PuzzleSessionTests.control(&session, "settings.clues", [2])
        #expect(clues == ActionResult.accepted)
        #expect(session.settings.clues == .off)
        #expect(session.watchPosition?.step == 0)
    }

    @Test func watchStopReturnsToThePlayLeft() throws {
        let left: Session = try PuzzleSessionTests.secondStarted()
        var session: Session = left
        let started: ActionResult? = PuzzleSessionTests.control(&session, "watch.start", [1])
        #expect(started == ActionResult.accepted)
        for _ in 0..<2 {
            let stepped: ActionResult? = PuzzleSessionTests.control(&session, "watch.step", [])
            #expect(stepped == ActionResult.accepted)
        }
        #expect(session.save == left.save)
        let stopped: ActionResult? = PuzzleSessionTests.control(&session, "watch.stop", [])
        #expect(stopped == ActionResult.accepted)
        #expect(session.watchPosition == nil)
        #expect(session.levelID == "ad-002")
        #expect(session.playState == left.playState)
        #expect(session.save == left.save)
        #expect(PuzzleSessionTests.digest(session) == PuzzleSessionTests.digest(left))
        let moved: ActionResult? = PuzzleSessionTests.play(&session, .add(amount: 3, tick: 2))
        #expect(moved == ActionResult.accepted)
    }

    @Test func shownIsTheWatchedCopyWhileWatchingElseThePlay() throws {
        var session: Session = try PuzzleSessionTests.secondStarted()
        let before = session.shown
        #expect(before.watching == false)
        #expect(before.level.id == "ad-002")
        #expect(before.state == session.playState)
        let started: ActionResult? = PuzzleSessionTests.control(&session, "watch.start", [1])
        #expect(started == ActionResult.accepted)
        let watched = session.shown
        #expect(watched.watching == true)
        #expect(watched.level.id == "ad-001")
        let play = try #require(session.watchState?.play)
        #expect(watched.state == AdderGame.state(of: play))
        let stopped: ActionResult? = PuzzleSessionTests.control(&session, "watch.stop", [])
        #expect(stopped == ActionResult.accepted)
        #expect(session.shown.watching == false)
        #expect(session.shown.level.id == "ad-002")
    }

    // MARK: Digest

    @Test func theDigestIgnoresSettingsHintsWatchingAndDropped() throws {
        let base: Session = try PuzzleSessionTests.secondStarted()
        let expected: StateDigest = PuzzleSessionTests.digest(base)

        var settings: Session = base
        let tutorial: ActionResult? = PuzzleSessionTests.control(&settings, "settings.tutorial", [0])
        let clues: ActionResult? = PuzzleSessionTests.control(&settings, "settings.clues", [1])
        #expect(tutorial == ActionResult.accepted)
        #expect(clues == ActionResult.accepted)
        #expect(PuzzleSessionTests.digest(settings) == expected)

        var hinted: Session = base
        for _ in 0..<2 {
            let hint: ActionResult? = PuzzleSessionTests.control(&hinted, "hint.next", [])
            #expect(hint == ActionResult.accepted)
        }
        #expect(hinted.hintLevel == 2)
        #expect(PuzzleSessionTests.digest(hinted) == expected)

        var watching: Session = base
        let started: ActionResult? = PuzzleSessionTests.control(&watching, "watch.start", [1])
        let stepped: ActionResult? = PuzzleSessionTests.control(&watching, "watch.step", [])
        #expect(started == ActionResult.accepted)
        #expect(stepped == ActionResult.accepted)
        #expect(PuzzleSessionTests.digest(watching) == expected)

        let dropped: Session = Session(catalog: base.catalog, levelID: base.levelID, play: base.play,
                                       aided: base.aided, progress: base.progress, kept: base.kept,
                                       settings: base.settings, dropped: 3)
        #expect(PuzzleSessionTests.digest(dropped) == expected)
    }

    @Test func theDigestCoversTheAidedFlag() throws {
        let base: Session = try PuzzleSessionTests.secondStarted()
        var aided: Session = base
        for _ in 0..<3 {
            let hint: ActionResult? = PuzzleSessionTests.control(&aided, "hint.next", [])
            #expect(hint == ActionResult.accepted)
        }
        #expect(aided.aided == true)
        #expect(PuzzleSessionTests.digest(aided) != PuzzleSessionTests.digest(base))
    }

    // MARK: Restore

    @Test func restoreOfTheEncodedSaveGivesTheSameSaveAndDigest() throws {
        let session: Session = try PuzzleSessionTests.secondStarted()
        let payload: Data = session.save.encoded()
        let restored: Session = try Session.restore(payload: payload)
        #expect(restored.save == session.save)
        #expect(PuzzleSessionTests.digest(restored) == PuzzleSessionTests.digest(session))
        #expect(restored.dropped == 0)
        #expect(restored.watchPosition == nil)
        #expect(restored.hintLevel == 0)
        #expect(restored.save.encoded() == payload)
    }

    @Test func restoreDropsAndCountsABadKeptSolution() throws {
        let good: Solution = AdderFixture.solution("ad-001", amounts: [3], moves: 1)
        let bad: Solution = AdderFixture.solution("ad-002", amounts: [1], moves: 1)
        let start: AdderState = AdderState(level: "ad-002", value: 0, moves: 0, tick: 0, status: .playing)
        let save: PuzzleSave<AdderGame> = PuzzleSave<AdderGame>(level: "ad-002", play: start, aided: false,
                                                                progress: AdderFixture.twoSolved(),
                                                                kept: [good, bad], settings: GuideSettings.standard)
        let restored: Session = try Session.restore(payload: save.encoded())
        #expect(restored.dropped == 1)
        #expect(restored.kept == [good])
        #expect(restored.levelID == "ad-002")
        #expect(restored.playState == start)
    }

    @Test func restoreRefusesADamagedPayload() {
        #expect(throws: PuzzleSaveRefusal<AdderCodes>.damaged) {
            _ = try Session.restore(payload: Data("[]".utf8))
        }
    }

    // MARK: The apply prelude (T-R03G0408-033)

    /// The declared controls of the prelude tests: one play control and the tail controls of levels 1 … 3.
    fileprivate static let declared: [ExperienceControl] =
        [ExperienceControl(id: "play.add", ranges: [-9.0...9.0]), ExperienceControl(id: "play.commit")]
        + PuzzleCoreParts.tailControls(levelNumbers: 1...3, hints: true)

    /// Applies `action` through the prelude with the adder's play controls.
    fileprivate static func prelude(_ session: inout Session, _ action: ExperienceAction) -> ActionResult {
        session.apply(action, controls: declared,
                      playAction: { (control: String, values: [Int], tick: Int) -> AdderAction? in
                          switch control {
                          case "play.add": return .add(amount: values[0], tick: tick)
                          case "play.commit": return .commit(tick: tick)
                          default: return nil
                          }
                      })
    }

    @Test func thePreludeRefusesAnUndeclaredControlAsTheInputCheckDoes() throws {
        var session: Session = try Self.opening()
        let before: StateDigest = Self.digest(session)
        let action: ExperienceAction = ExperienceAction(control: "play.nope", values: [], step: 1)
        let expected: ActionRejection = try #require(ExperienceInput.validate(control: action.control,
                                                                            values: action.values,
                                                                            controls: Self.declared))
        let result: ActionResult = Self.prelude(&session, action)
        #expect(result == .rejected(expected))
        #expect(Self.digest(session) == before)
    }

    @Test func thePreludeRefusesAValueThatIsNotWhole() throws {
        var session: Session = try Self.opening()
        let before: StateDigest = Self.digest(session)
        let result: ActionResult = Self.prelude(&session, ExperienceAction(control: "play.add", values: [1.5], step: 1))
        #expect(result == Self.refused("tt-g08.not-whole"))
        #expect(Self.digest(session) == before)
        #expect(session.trace == ActionTrace<AdderAction>())
    }

    @Test func thePreludePassesWholeValuesAndTheStepToThePlay() throws {
        var session: Session = try Self.opening()
        let added: ActionResult = Self.prelude(&session, ExperienceAction(control: "play.add", values: [3], step: 1))
        #expect(added == .accepted)
        #expect(session.playState.value == 3)
        let stale: ActionResult = Self.prelude(&session, ExperienceAction(control: "play.add", values: [1], step: 0))
        #expect(stale == Self.refused("tt-g08.staleTick"))
        let hinted: ActionResult = Self.prelude(&session, ExperienceAction(control: "hint.next", values: [], step: 2))
        #expect(hinted == .accepted)
        #expect(session.hintLevel == 1)
    }

    // MARK: Guide records (T-R03G1608-004)

    fileprivate typealias GuideSession = PuzzleSession<GuideGame>

    /// The opening session of the game with cards.
    fileprivate static func guideOpening() throws -> GuideSession {
        try #require(GuideSession.opening(catalog: AdderCatalog.standard))
    }

    /// Applies `control` with `values` (and `move`) and expects it accepted.
    fileprivate static func accept(_ session: inout GuideSession, _ control: String, _ values: [Int] = [],
                                   move: AdderAction? = nil) {
        let result: ActionResult? = session.apply(control: control, values: values, move: move)
        #expect(result == ActionResult.accepted, "\(control) \(values)")
    }

    /// The digest of `session` under the fixed builder and domain of these tests.
    fileprivate static func guideDigest(_ session: GuideSession) -> StateDigest {
        var builder: DigestBuilder = DigestBuilder(domain: "tt-session")
        session.writeDigest(domain: "tt-g08", into: &builder)
        return builder.finish()
    }

    @Test func guideCardRecordsTheOpenLevelOnce() throws {
        var session: GuideSession = try Self.guideOpening()
        let before: StateDigest = Self.guideDigest(session)
        #expect(session.progress.cards.isEmpty)
        Self.accept(&session, "guide.card")
        #expect(session.progress.cards == ["ad-001"])
        #expect(session.progress.tutorialStep == 0 && session.progress.last == nil)
        let after: StateDigest = Self.guideDigest(session)
        #expect(after != before, "the digest covers the progress")
        Self.accept(&session, "guide.card")
        #expect(session.progress.cards == ["ad-001"], "a card seen twice is recorded once")
        #expect(Self.guideDigest(session) == after)
        let restored: GuideSession = try GuideSession.restore(payload: session.save.encoded())
        #expect(restored.progress.cards == ["ad-001"])
        #expect(Self.guideDigest(restored) == after)
    }

    @Test func guideCardWithoutTutorialOrCardChangesNothing() throws {
        // The tutorial is off on a card level.
        var off: GuideSession = try Self.guideOpening()
        Self.accept(&off, "settings.tutorial", [0])
        let offSave: PuzzleSave<GuideGame> = off.save
        Self.accept(&off, "guide.card")
        #expect(off.save == offSave)
        #expect(off.progress.cards.isEmpty)
        // "ad-002" has no card, with the tutorial on.
        var plain: GuideSession = try Self.guideOpening()
        Self.accept(&plain, "play.add", move: .add(amount: 3, tick: 1))
        Self.accept(&plain, "play.commit", move: .commit(tick: 2))
        Self.accept(&plain, "level.open", [2])
        #expect(plain.settings.tutorial)
        let plainSave: PuzzleSave<GuideGame> = plain.save
        let digest: StateDigest = Self.guideDigest(plain)
        Self.accept(&plain, "guide.card")
        #expect(plain.save == plainSave)
        #expect(Self.guideDigest(plain) == digest)
    }

    @Test func guideStepOnlyGrows() throws {
        var session: GuideSession = try Self.guideOpening()
        let sent: [Int] = [0, 2, 1, 0, 2, 3, 2]
        let stored: [Int] = [0, 2, 2, 2, 2, 3, 3]
        for index in 0..<sent.count {
            let before: StateDigest = Self.guideDigest(session)
            let previous: Int = session.progress.tutorialStep
            Self.accept(&session, "guide.step", [sent[index]])
            #expect(session.progress.tutorialStep == stored[index], "request \(index)")
            let grew: Bool = stored[index] != previous
            #expect((Self.guideDigest(session) != before) == grew, "request \(index)")
        }
        #expect(session.progress.cards.isEmpty)
        // The step does not depend on the tutorial setting.
        var off: GuideSession = try Self.guideOpening()
        Self.accept(&off, "settings.tutorial", [0])
        Self.accept(&off, "guide.step", [2])
        #expect(off.progress.tutorialStep == 2)
        // A step above the finished one, a negative one and a wrong number of values are refused by the input check,
        // and a fraction by the whole-number check.
        let controls: [ExperienceControl] = PuzzleCoreParts.guideControls(finishedStep: GuideRules.finishedStep)
        let refused: [[Double]] = [[4], [-1], [], [1, 2], [0.5]]
        for values in refused {
            let saved: PuzzleSave<GuideGame> = off.save
            let result: ActionResult = off.apply(ExperienceAction(control: "guide.step", values: values, step: 1),
                                                 controls: controls,
                                                 playAction: { (_: String, _: [Int], _: Int) -> AdderAction? in nil })
            #expect(result != ActionResult.accepted, "\(values)")
            #expect(off.save == saved, "\(values)")
        }
    }

    @Test func guideRecordsAreRefusedWhileWatching() throws {
        var session: GuideSession = try Self.guideOpening()
        Self.accept(&session, "play.add", move: .add(amount: 3, tick: 1))
        Self.accept(&session, "play.commit", move: .commit(tick: 2))
        Self.accept(&session, "watch.start", [1])
        Self.accept(&session, "watch.step")
        let saved: PuzzleSave<GuideGame> = session.save
        let requests: [(control: String, values: [Int])] = [(control: "guide.card", values: []),
                                                            (control: "guide.step", values: [2])]
        for request in requests {
            let result: ActionResult? = session.apply(control: request.control, values: request.values, move: nil)
            #expect(result == Self.refused("tt-g08.watching"), "\(request.control)")
            #expect(session.save == saved, "\(request.control)")
            #expect(session.watchPosition?.step == 1, "\(request.control)")
        }
        Self.accept(&session, "watch.stop")
        for request in requests { Self.accept(&session, request.control, request.values) }
        #expect(session.progress.cards == ["ad-001"] && session.progress.tutorialStep == 2)
    }

    @Test func guideRecordsKeepLadderTraceAidedAndMoves() throws {
        var session: GuideSession = try Self.guideOpening()
        Self.accept(&session, "play.add", move: .add(amount: 1, tick: 1))
        Self.accept(&session, "hint.next")
        Self.accept(&session, "hint.next")
        let left: GuideSession = session
        Self.accept(&session, "guide.card")
        Self.accept(&session, "guide.step", [1])
        #expect(session.progress.cards == ["ad-001"] && session.progress.tutorialStep == 1)
        #expect(session.hintLevel == 2, "the ladder is not reset")
        #expect(session.aided == false, "the play is not marked aided")
        #expect(session.trace == left.trace, "the trace goes on")
        #expect(session.playState == left.playState, "no move and no tick is spent")
        #expect(session.levelID == left.levelID && session.settings == left.settings)
        // The solve after the records is unaided and keeps the whole play.
        Self.accept(&session, "play.add", move: .add(amount: 2, tick: 2))
        Self.accept(&session, "play.commit", move: .commit(tick: 3))
        #expect(session.progress.unaided == ["ad-001"])
        #expect(session.kept == [AdderFixture.solution("ad-001", amounts: [1, 2], moves: 2)])
        #expect(session.progress.cards == ["ad-001"] && session.progress.tutorialStep == 1)
    }
}

/// The progress rules of ``GuideGame``: the adder's, with idea cards at "ad-001" and "ad-003" and 3 tutorial steps
/// (T-R03G1608-004; the adder game itself has no card).
private enum GuideRules: LevelProgressRules {
    static var idPrefix: String { AdderRules.idPrefix }
    static var levelCount: Int { AdderRules.levelCount }
    static var perBand: Int { AdderRules.perBand }
    static var bandOpening: Int { AdderRules.bandOpening }
    static var finishedStep: Int { 3 }
    static var cardIDs: [String] { ["ad-001", "ad-003"] }
    static var reasonCode: String { AdderRules.reasonCode }
    static var completeHeader: String { AdderRules.completeHeader }
}

/// The adder game under ``GuideRules``; every other member forwards to `AdderGame`.
private enum GuideGame: PuzzleSessionGame {
    typealias Codes = AdderCodes
    typealias Rules = GuideRules
    typealias Action = AdderAction
    typealias Level = AdderLevel
    typealias Catalog = AdderCatalog
    typealias Play = AdderPlay
    typealias State = AdderState

    static var playKeys: Set<String> { AdderGame.playKeys }

    static func loadCatalog() throws -> AdderCatalog {
        try AdderGame.loadCatalog()
    }

    static func level(_ id: String, in catalog: AdderCatalog) -> AdderLevel? {
        AdderGame.level(id, in: catalog)
    }

    static func playObject(_ state: AdderState, aided: Bool) -> [String: Any] {
        AdderGame.playObject(state, aided: aided)
    }

    static func state(from object: [String: Any], level: AdderLevel)
        throws(PuzzleSaveRefusal<AdderCodes>) -> AdderState {
        try AdderGame.state(from: object, level: level)
    }

    static func freshPlay(_ level: AdderLevel) -> AdderPlay {
        AdderGame.freshPlay(level)
    }

    static func restoredPlay(_ level: AdderLevel, _ state: AdderState) -> AdderPlay? {
        AdderGame.restoredPlay(level, state)
    }

    static func state(of play: AdderPlay) -> AdderState {
        AdderGame.state(of: play)
    }

    static func level(of play: AdderPlay) -> AdderLevel {
        AdderGame.level(of: play)
    }

    static func verifies(_ solution: KeptSolution<AdderAction>, level: AdderLevel) -> Bool {
        AdderGame.verifies(solution, level: level)
    }

    static func reconcile(_ kept: [KeptSolution<AdderAction>], catalog: AdderCatalog)
        -> (kept: [KeptSolution<AdderAction>], dropped: Int) {
        AdderGame.reconcile(kept, catalog: catalog)
    }

    static func perform(_ action: AdderAction, on play: inout AdderPlay) -> PuzzleMoveResult {
        AdderGame.perform(action, on: &play)
    }

    static func end(of state: AdderState) -> PuzzleEnd? {
        AdderGame.end(of: state)
    }

    static func movesSpent(_ state: AdderState) -> Int {
        AdderGame.movesSpent(state)
    }

    static func fingerprint(_ state: AdderState) -> String {
        AdderGame.fingerprint(state)
    }
}
