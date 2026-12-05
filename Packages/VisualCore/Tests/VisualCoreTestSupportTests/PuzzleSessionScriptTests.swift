// PuzzleSessionScriptTests — feature R03-G05-09 (agent H) (research D9 M6): the shared session steps on a plain
// main-actor host over the test-only tally puzzle (`TallyPuzzle.swift`); the games' UIKit hosts are proven by their
// own simulator runs.
// - `ruleCode`: "action.rule.<code>".
// - `staleAndLocked`: a stale add and the locked tl-002 leave the digest and the save unchanged, the refusal text is
//   shown and announced, the game's own problems come between the two refusals, the checkpoint is taken last; a
//   host that shows nothing reports the copies' texts.
// - `saveRestoreWatch`: on tl-001 solved, the four checkpoints save, restore, watch-start, watch-end follow the
//   earlier ones, the restored host replaces the old one, both hosts are finished with the copies' labels, the
//   watch runs 3 steps; a first run writes nothing and compares with a pinned transcript of its own checkpoints
//   (no issue); a wrong watch count, a wrong name list and a transcript that cannot load are reported; writing logs
//   the written line and records the written note per `failAfterWriting`.
// Explicit types, plain loops; no clock, no random source; one file written under the temporary directory.
import Foundation
import Testing
import VisualCoreExperience
import VisualCoreTestSupport

/// A plain session host over a tally core: the driver, the status text, the announcements and the finish labels.
@MainActor final class TallyHost: PuzzleSessionHosting {
    /// The core and the tick of its last action.
    private(set) var driver: CoreDriver<TallyCore>
    /// The refusal text shown until the next accepted action.
    private(set) var refusalText: String? = nil
    /// Every text announced, in order.
    private(set) var announcements: [String] = []
    /// The result code of the last action.
    private(set) var lastCode: String = "accepted"
    /// The labels passed to `finish`, shared by every host of one session.
    let finished: FinishLog
    /// Whether the host shows texts on its status line (false makes the refusal checks fail).
    let shows: Bool

    /// A host over `core` at its play's tick.
    init(core: TallyCore, finished: FinishLog, shows: Bool = true) {
        self.driver = CoreDriver<TallyCore>(core: core, tick: core.playState.tick)
        self.finished = finished
        self.shows = shows
    }

    var core: TallyCore { driver.core }
    var shownText: String? { shows ? (refusalText ?? core.watchText) : nil }
    var lastAnnouncement: String? { announcements.last }
    var hasSelection: Bool { false }

    func act(_ control: String, _ values: [Double] = []) throws -> ActionResult {
        let result: ActionResult = driver.act(control, values)
        lastCode = result.code
        if result.isAccepted { refusalText = nil }
        return result
    }

    /// Applies `tally.add amount` at its own `tick` without raising the driver's tick (the stale path of the
    /// games' hosts).
    func applyAdd(amount: Int, tick: Int) -> ActionResult {
        var core: TallyCore = driver.core
        let result: ActionResult = core.apply(ExperienceAction(control: "tally.add", values: [Double(amount)],
                                                               step: tick))
        driver = CoreDriver<TallyCore>(core: core, tick: driver.tick)
        lastCode = result.code
        return result
    }

    func coreDigest() throws -> String {
        try driver.digest(domain: TallyFixture.experienceID)
    }

    func checkpoint(_ name: String) throws -> SessionCheckpoint {
        SessionCheckpoint(name: name, core: try coreDigest(), frame: TallyGame.fingerprint(core.shown.state),
                          accessibility: "status: \(shownText ?? "")")
    }

    func showRefusal(_ text: String) {
        refusalText = text
        if shows { announcements.append(text) }
    }

    func finish(_ label: String) {
        finished.labels.append(label)
    }
}

/// The finish labels of one session's hosts.
@MainActor final class FinishLog {
    /// The labels, in order.
    var labels: [String] = []
}

/// A transcript that is not there.
struct MissingTranscript: Error, CustomStringConvertible {
    var description: String { "no pinned transcript" }
}

@Suite(.serialized) @MainActor struct PuzzleSessionScriptTests {
    /// The checkpoint names of the test session.
    static let names: [String] = ["fresh", "stale", "solve", "save", "restore", "watch-start", "watch-end"]

    /// The fixture a writing test writes, under the temporary directory.
    static func fixture() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("tt-h09-session-transcript.json")
    }

    /// A tail over `names` (nil: `names` of the suite), comparing with a pinned transcript unless a test writes.
    static func tail(names: [String]? = nil, loadFailure: SessionTranscript.LoadFailure = .recordAndReturn,
                     failAfterWriting: Bool = true) -> PuzzleSessionTail {
        PuzzleSessionTail(names: names ?? Self.names, fixture: fixture(), writtenName: .fileName,
                          failAfterWriting: failAfterWriting, loadFailure: loadFailure)
    }

    /// The session up to the solved tl-001: fresh, stale (with `staleAndLocked`), solve. Records into `issues`.
    static func firstSteps(_ host: TallyHost, issues: inout [String]) throws -> [SessionCheckpoint] {
        var session: [SessionCheckpoint] = [try host.checkpoint("fresh")]
        var recorded: [String] = []
        let stale: SessionCheckpoint = try PuzzleSessionScript.staleAndLocked(
            host: host, name: "stale", lockedNumber: 2,
            stale: { () throws -> ActionResult in host.applyAdd(amount: 1, tick: host.core.playState.tick - 1) },
            afterStale: { () -> [String] in host.lastCode == "accepted" ? ["stale: accepted"] : [] },
            record: { (text: String) -> Void in recorded.append(text) })
        session.append(stale)
        _ = try host.act("tally.add", [3])
        _ = try host.act("play.commit")
        session.append(try host.checkpoint("solve"))
        issues.append(contentsOf: recorded)
        return session
    }

    /// Runs the whole test session and returns its checkpoints, the issues and the finish labels.
    static func run(tail: PuzzleSessionTail, watchCount: Int?, writing: Bool = false,
                    pinned: () throws -> SessionTranscript,
                    log: (String) -> Void = { (_: String) -> Void in })
        async throws -> (session: [SessionCheckpoint], issues: [String], labels: [String]) {
        let finished: FinishLog = FinishLog()
        var host: TallyHost = TallyHost(core: try await TallyCore.prepare(seed: 0), finished: finished)
        var issues: [String] = []
        var session: [SessionCheckpoint] = try firstSteps(host, issues: &issues)
        try PuzzleSessionScript.saveRestoreWatch(
            host: &host, session: &session, seed: 0, watchCount: watchCount, tail: tail, writing: writing,
            makeHost: { (core: TallyCore) throws -> TallyHost in TallyHost(core: core, finished: finished) },
            sameShown: { (watched: TallyState, saved: TallyState) -> Bool in watched.value == saved.value },
            pinned: pinned, record: { (text: String) -> Void in issues.append(text) }, log: log)
        #expect(host.core.watchText == nil && host.core.levelID == "tl-001", "the restored host is the caller's host")
        return (session, issues, finished.labels)
    }

    @Test func ruleCodeIsTheEnginesRuleCode() {
        #expect(PuzzleSessionScript.ruleCode("tt-h09.locked") == "action.rule.tt-h09.locked")
    }

    @Test func staleAndLockedLeavesTheStateAndShowsTheRefusal() async throws {
        let host: TallyHost = TallyHost(core: try await TallyCore.prepare(seed: 0), finished: FinishLog())
        var issues: [String] = []
        let session: [SessionCheckpoint] = try Self.firstSteps(host, issues: &issues)
        #expect(issues.isEmpty, "\(issues)")
        #expect(session.count == 3 && session[1].name == "stale")
        #expect(session[1].accessibility == "status: Locked: solve level 1 first.")
        #expect(session[1].core == session[0].core, "the refusals changed the digest")
        #expect(host.announcements == ["Locked: solve level 1 first."])
    }

    @Test func aHostThatShowsNothingIsReported() async throws {
        let host: TallyHost = TallyHost(core: try await TallyCore.prepare(seed: 0), finished: FinishLog(),
                                        shows: false)
        var issues: [String] = []
        _ = try PuzzleSessionScript.staleAndLocked(
            host: host, name: "stale-tick", lockedNumber: 2,
            stale: { () throws -> ActionResult in try host.act("tally.add", [1]) },
            record: { (text: String) -> Void in issues.append(text) })
        #expect(issues == ["stale-tick: accepted", "stale-tick: the digest changed", "stale-tick: the save changed",
                           "stale-tick: the locked refusal changed the digest",
                           "stale-tick: the locked refusal changed the save",
                           "stale-tick: the refusal is announced", "stale-tick: the refusal is shown"],
                "\(issues)")
    }

    @Test func saveRestoreWatchMatchesItsOwnPinnedTranscript() async throws {
        let first = try await Self.run(
            tail: Self.tail(), watchCount: 2,
            pinned: { () throws -> SessionTranscript in throw MissingTranscript() })
        #expect(first.issues == ["no pinned transcript"], "\(first.issues)")
        var names: [String] = []
        for checkpoint in first.session { names.append(checkpoint.name) }
        #expect(names == Self.names)
        #expect(first.labels == [PuzzleSessionTail.beforeRestoreLabel, PuzzleSessionTail.afterRestoreLabel])
        let pinned: SessionTranscript = SessionTranscript(checkpoints: first.session)
        let second = try await Self.run(tail: Self.tail(), watchCount: 2,
                                        pinned: { () throws -> SessionTranscript in pinned })
        #expect(second.issues.isEmpty, "\(second.issues)")
        #expect(second.session == first.session)
        #expect(first.session[3].core == first.session[4].core, "the restore changed the digest")
        #expect(first.session[5].accessibility == "status: Step 0 of 2")
        #expect(first.session[6].accessibility == "status: ", "watch.stop clears the watching text")
    }

    @Test func aWrongWatchCountAndNameListAreReported() async throws {
        let pinnedNone: () throws -> SessionTranscript = { () throws -> SessionTranscript in
            SessionTranscript(checkpoints: [])
        }
        let shortNames: [String] = ["fresh", "stale"]
        let result = try await Self.run(tail: Self.tail(names: shortNames), watchCount: 5, pinned: pinnedNone)
        #expect(result.issues.contains("watch-start: the kept solution holds 2 actions"), "\(result.issues)")
        let ran: String = "the session ran \(Self.names)"
        #expect(result.issues.contains(ran), "\(result.issues)")
        #expect(result.issues.contains("fresh: missing from the pinned transcript"), "\(result.issues)")
        let nilCount = try await Self.run(tail: Self.tail(), watchCount: nil, pinned: pinnedNone)
        #expect(nilCount.issues.contains("watch-start: the kept solution holds 2 actions"), "\(nilCount.issues)")
    }

    @Test func aMissingFixtureIsRecordedAndThrownWhenAsked() async throws {
        var thrown: Bool = false
        do {
            _ = try await Self.run(
                tail: Self.tail(loadFailure: .recordMissingAndThrow), watchCount: 2,
                pinned: { () throws -> SessionTranscript in
                    throw RegressionFixtureError.notInBundle("Fixtures/session-transcript.json")
                })
        } catch {
            thrown = true
        }
        #expect(thrown)
    }

    @Test func writingLogsTheLineAndRecordsTheNotePerParameter() async throws {
        let flags: [Bool] = [true, false]
        for flag in flags {
            var lines: [String] = []
            let tail: PuzzleSessionTail = Self.tail(failAfterWriting: flag)
            let result = try await Self.run(
                tail: tail, watchCount: 2, writing: true,
                pinned: { () throws -> SessionTranscript in throw MissingTranscript() },
                log: { (line: String) -> Void in lines.append(line) })
            let written: String = "PROBE session-transcript written=tt-h09-session-transcript.json checkpoints=7"
            #expect(lines == [written], "\(lines)")
            #expect(result.issues == (flag ? [SessionTranscript.writtenNote] : []), "\(result.issues)")
            let data: Data = try Data(contentsOf: tail.fixture)
            #expect(try SessionTranscript.decode(data) == SessionTranscript(checkpoints: result.session))
            try? FileManager.default.removeItem(at: tail.fixture)
        }
    }
}
