// PuzzleSessionScript.swift — feature R03-G05-09 (agent H) (research D9 M6): the game-independent steps of the
// round-three level puzzles' scripted session, lifted from Harmonic Archipelago's, Prism Symphony's and Ripple
// Clockwork's session tests so Color Alchemy Spires does not write a fourth copy:
//   staleAndLocked     step 3: a play action older than the play's last tick is refused `<prefix>.staleTick` with
//                      the digest and the save unchanged (the game sends it and checks its cue), then the locked
//                      level n is refused `<prefix>.locked`, digest and save unchanged, and its text is shown and
//                      announced; the checkpoint is taken;
//   saveRestoreWatch   steps 9 … 12 and the tail: save (the payload is the canonical save), restore (a new host over
//                      the restored core: same digest and save, nothing dropped, not watching, no selection),
//                      watch-start (the kept solution of level 1 at "Step 0 of n", shown, digest unchanged),
//                      watch-end (`WatchRun.watchToEnd`, the refusal `<prefix>.watch-end` with the digest unchanged,
//                      "Step n of n", the watched copy solved as saved, `watch.stop`), the names check and the
//                      shared `SessionTranscript.checkOrWrite` with the game's parameters.
// The game keeps its gesture steps, its drain and its refusal texts; it hands its host over through the small
// `PuzzleSessionHosting` protocol. Checkpoints are taken by the host in the copies' order, so the PROBE lines and the
// transcript bytes are unchanged. The issue texts are the copies' (the checkpoint name first). No Testing import:
// every problem goes to `record` in the copies' order. Platform-neutral (main actor only): the hosts are UIKit hosts
// on iOS; the host tests use a plain one. No clock, no random source; file access only in the transcript tail.
import Foundation
import VisualCoreExperience
import VisualCoreSimulation

/// A session host of a round-three level puzzle as the shared script drives it: the core, the status line, the last
/// announcement, the selection, the actions sent through the host's driver and the checkpoint. The game's own host
/// (input view, guide panel, lit drawing) conforms with a few one-line members.
@MainActor
public protocol PuzzleSessionHosting: AnyObject {
    /// The puzzle core the host drives.
    associatedtype Core: PuzzleExperienceCore

    /// The driven core.
    var core: Core { get }
    /// The text the status line shows now (the guide panel's `shownText`), or nil.
    var shownText: String? { get }
    /// The last text the guide panel announced, or nil.
    var lastAnnouncement: String? { get }
    /// Whether the input view has a selection.
    var hasSelection: Bool { get }

    /// Sends `control` with `values` through the host's driver at the next tick, records the result code, clears the
    /// refusal text when accepted and refreshes the view and the panel.
    func act(_ control: String, _ values: [Double]) throws -> ActionResult
    /// The state digest of the core as the engine computes it (builder domain the experience id).
    func coreDigest() throws -> String
    /// The checkpoint `name` of the current state; prints its PROBE line.
    func checkpoint(_ name: String) throws -> SessionCheckpoint
    /// Shows `text` on the status line, which announces it.
    func showRefusal(_ text: String)
    /// Destroys the host's render resources and checks that nothing leaked (the host records its own issues).
    func finish(_ label: String)
}

/// The game's parameters of the session tail: the checkpoint names of steps 9 … 12, the level watched, the watch
/// limit, the full name list and the transcript parameters of `SessionTranscript.checkOrWrite`.
public struct PuzzleSessionTail: Sendable, Equatable {
    /// The names of every checkpoint of the session, in order.
    public var names: [String]
    /// The source fixture written with `VC_WRITE_GOLDENS=1`.
    public var fixture: URL
    /// How the written transcript is named (Archipelago `.path`; Prism, Ripple `.fileName`).
    public var writtenName: SessionTranscript.WrittenName
    /// Whether writing records `SessionTranscript.writtenNote` (Prism, Ripple true; Archipelago false).
    public var failAfterWriting: Bool
    /// What a load failure of the pinned transcript does (Prism `.recordAndReturn`; Archipelago, Ripple
    /// `.recordMissingAndThrow`).
    public var loadFailure: SessionTranscript.LoadFailure
    /// The level number whose kept solution is watched: 1.
    public var watchLevel: Int
    /// The most `watch.step` actions tried: 80 (a kept solution holds at most 64 actions).
    public var maxWatchSteps: Int
    /// The name of step 9.
    public static let saveName: String = "save"
    /// The name of step 10.
    public static let restoreName: String = "restore"
    /// The name of step 11.
    public static let watchStartName: String = "watch-start"
    /// The name of step 12.
    public static let watchEndName: String = "watch-end"
    /// The finish label before the restore.
    public static let beforeRestoreLabel: String = "session before restore"
    /// The finish label after the last checkpoint.
    public static let afterRestoreLabel: String = "session after restore"

    /// A tail with the game's names and transcript parameters; level 1 watched, at most 80 steps. Cost: O(1).
    public init(names: [String], fixture: URL, writtenName: SessionTranscript.WrittenName, failAfterWriting: Bool,
                loadFailure: SessionTranscript.LoadFailure, watchLevel: Int = 1, maxWatchSteps: Int = 80) {
        self.names = names
        self.fixture = fixture
        self.writtenName = writtenName
        self.failAfterWriting = failAfterWriting
        self.loadFailure = loadFailure
        self.watchLevel = watchLevel
        self.maxWatchSteps = maxWatchSteps
    }
}

/// The shared steps of the round-three level puzzles' scripted session (see the file header). Main-actor static
/// functions; deterministic for equal hosts.
@MainActor
public enum PuzzleSessionScript {
    /// The code of a rule refusal as `ActionResult.code` gives it: "action.rule.<code>". Cost: O(1).
    public static func ruleCode(_ code: String) -> String {
        ActionRejection.rule(code: code).code
    }

    /// Step 3 (see the file header), checkpoint `name`. `stale` sends the stale play action through the game's own
    /// path and drains (for example `{ let r = host.apply(move); try host.drain(); return r }`); `afterStale` returns
    /// the game's own problems right after it (the cue delivered, the status text unchanged). Records, in order:
    /// "<name>: <code>" (not `<prefix>.<staleReason>`), "<name>: the digest changed", "<name>: the save changed",
    /// `afterStale`'s problems, "<name>: level.open <n> gave <code>", "<name>: the locked refusal changed the digest",
    /// "… the save", then "<name>: the refusal is announced" and "<name>: the refusal is shown" after
    /// `showRefusal(<the progress's refusal text>)`, or "<name>: <id> opens on a fresh progress".
    /// Cost: four digests, two actions and one checkpoint.
    /// - Returns: the host's checkpoint `name`, taken last.
    public static func staleAndLocked<Host: PuzzleSessionHosting>(
        host: Host, name: String, lockedNumber: Int, staleReason: String = "staleTick",
        stale: () throws -> ActionResult, afterStale: () -> [String] = { () -> [String] in [] },
        record: (String) -> Void
    ) throws -> SessionCheckpoint {
        typealias Codes = Host.Core.Game.Codes
        let digestBefore: String = try host.coreDigest()
        let saveBefore: PuzzleSave<Host.Core.Game> = host.core.save
        let staled: ActionResult = try stale()
        if staled.code != ruleCode(PuzzleRuleCode<Codes>.play(staleReason)) { record("\(name): \(staled.code)") }
        if try host.coreDigest() != digestBefore { record("\(name): the digest changed") }
        if host.core.save != saveBefore { record("\(name): the save changed") }
        for problem in afterStale() { record(problem) }
        let locked: ActionResult = try host.act("level.open", [Double(lockedNumber)])
        if locked.code != ruleCode(PuzzleRuleCode<Codes>.locked) {
            record("\(name): level.open \(lockedNumber) gave \(locked.code)")
        }
        if try host.coreDigest() != digestBefore { record("\(name): the locked refusal changed the digest") }
        if host.core.save != saveBefore { record("\(name): the locked refusal changed the save") }
        let lockedID: String = LevelProgress<Host.Core.Game.Rules>.id(of: lockedNumber)
        if case .failure(let refusal) = host.core.progress.open(lockedID) {
            host.showRefusal(refusal.text)
            if host.lastAnnouncement != refusal.text { record("\(name): the refusal is announced") }
            if host.shownText != refusal.text { record("\(name): the refusal is shown") }
        } else {
            record("\(name): \(lockedID) opens on a fresh progress")
        }
        return try host.checkpoint(name)
    }

    /// Steps 9 … 12 and the transcript tail (see the file header) on the solved session of `host`, appending the
    /// four checkpoints to `session`. `makeHost` builds the game's fresh host over the restored core (guide started);
    /// `watchCount` is the kept solution's action count the watching must report (nil never matches);
    /// `sameShown(watched, saved)` compares what the player sees (the games' settings). Records every problem in the
    /// copies' order, then "the session ran <names>" when the checkpoint names differ from `tail.names`, then the
    /// transcript's issues; `pinned`, `writing` and `log` go to `SessionTranscript.checkOrWrite` unchanged. `host`
    /// is the restored host afterwards (finished).
    /// Cost: one save, one restore, at most `tail.maxWatchSteps` + 3 actions, four checkpoints and one transcript
    /// read or write.
    /// - Throws: a host's, the restore's or the transcript's error.
    public static func saveRestoreWatch<Host: PuzzleSessionHosting>(
        host: inout Host, session: inout [SessionCheckpoint], seed: UInt64, watchCount: Int?,
        tail: PuzzleSessionTail, writing: Bool = RegressionFixtures.writingGoldens,
        makeHost: (Host.Core) throws -> Host,
        sameShown: (Host.Core.Game.State, Host.Core.Game.State) -> Bool,
        pinned: () throws -> SessionTranscript,
        record: (String) -> Void,
        log: (String) -> Void = { (line: String) -> Void in print(line) }
    ) throws {
        typealias Game = Host.Core.Game
        // 9. save: the canonical save bytes of the solved session.
        let payload: Data = try host.core.snapshotPayload()
        let savedDigest: String = try host.coreDigest()
        let saved: PuzzleSave<Game> = host.core.save
        if payload != saved.encoded() { record("\(PuzzleSessionTail.saveName): the payload is the canonical save") }
        session.append(try host.checkpoint(PuzzleSessionTail.saveName))

        // 10. restore: the save decoded into a new core, shown by a new host.
        host.finish(PuzzleSessionTail.beforeRestoreLabel)
        let restored: Host.Core = try Host.Core.restore(payload: payload, seed: seed)
        host = try makeHost(restored)
        let restore: String = PuzzleSessionTail.restoreName
        if try host.coreDigest() != savedDigest { record("\(restore): the digest differs from the saved one") }
        if host.core.save != saved { record("\(restore): the restored save differs") }
        if host.core.dropped != 0 { record("\(restore): \(host.core.dropped) kept solutions dropped") }
        if host.core.watchPosition != nil { record("\(restore): watching was restored") }
        if host.hasSelection { record("\(restore): the new view has no selection") }
        session.append(try host.checkpoint(restore))

        // 11. watch-start: the kept solution on a fresh copy, position 0.
        let start: String = PuzzleSessionTail.watchStartName
        let started: ActionResult = try host.act("watch.start", [Double(tail.watchLevel)])
        if !started.isAccepted { record("\(start): \(started.code)") }
        let count: Int = host.core.watchPosition?.count ?? -1
        if !(count > 0 && count == watchCount) { record("\(start): the kept solution holds \(count) actions") }
        if host.core.watchText != "Step 0 of \(count)" { record("\(start): \(host.core.watchText ?? "nil")") }
        if host.shownText != host.core.watchText { record("\(start): the status shows the watching text") }
        if try host.coreDigest() != savedDigest { record("\(start): watching changed the digest") }
        session.append(try host.checkpoint(start))

        // 12. watch-end: step to the end (the next step is refused watch-end, digest unchanged), then stop.
        let end: String = PuzzleSessionTail.watchEndName
        let watcher: Host = host
        let run: WatchRun = try WatchRun.watchToEnd(
            limit: tail.maxWatchSteps,
            step: { () throws -> ActionResult in try watcher.act("watch.step", []) },
            digest: { () throws -> String in try watcher.coreDigest() })
        if let stepped = run.end {
            if stepped.code != ruleCode(PuzzleRuleCode<Game.Codes>.watchEnd) {
                record("\(end): step \(run.steps + 1): \(stepped.code)")
            }
            if run.refusalChangedDigest { record("\(end): the refused step changed the digest") }
        }
        if !run.ended { record("\(end): watching did not end within \(tail.maxWatchSteps) steps") }
        if run.steps != count { record("\(end): \(run.steps) steps of \(count)") }
        if host.core.watchText != "Step \(count) of \(count)" { record("\(end): \(host.core.watchText ?? "nil")") }
        var watched: Game.State? = nil
        if let watching = host.core.watchState { watched = Game.state(of: watching.play) }
        var watchedEnd: PuzzleEnd? = nil
        var sameAsSaved: Bool = false
        if let watched {
            watchedEnd = Game.end(of: watched)
            sameAsSaved = sameShown(watched, saved.play)
        }
        if watchedEnd != .solved { record("\(end): the watched copy is not solved") }
        if !sameAsSaved { record("\(end): the watched settings differ from the solve") }
        let digestWhileWatching: String = try host.coreDigest()
        let stopped: ActionResult = try host.act("watch.stop", [])
        if !stopped.isAccepted { record("\(end): watch.stop gave \(stopped.code)") }
        if host.core.watchPosition != nil { record("\(end): still watching after watch.stop") }
        let digestAfter: String = try host.coreDigest()
        if !(digestAfter == digestWhileWatching && digestWhileWatching == savedDigest) {
            record("\(end): watching changed the digest")
        }
        if host.core.save != saved { record("\(end): watching changed the save") }
        session.append(try host.checkpoint(end))
        host.finish(PuzzleSessionTail.afterRestoreLabel)

        // The transcript: the named checkpoints in order, compared (or written with VC_WRITE_GOLDENS=1).
        var ran: [String] = []
        for checkpoint in session { ran.append(checkpoint.name) }
        if ran != tail.names { record("the session ran \(ran)") }
        try SessionTranscript.checkOrWrite(session, names: tail.names, fixture: tail.fixture, writing: writing,
                                           writtenName: tail.writtenName, failAfterWriting: tail.failAfterWriting,
                                           loadFailure: tail.loadFailure, pinned: pinned, record: record, log: log)
    }
}

extension PuzzleSessionScript {
    /// The problems right after a stale action (R03-G16-09, lifted from Polar Waveglass's session): its cue was
    /// delivered exactly once and the status line still shows what it showed before, because `staleTick` has no
    /// spoken text. The body of the `afterStale` closure of
    /// ``staleAndLocked(host:name:lockedNumber:staleReason:stale:afterStale:record:)``.
    ///
    /// Range: `cues` are the names of every cue delivered so far, `cuesBefore` their number before the action (0 or
    /// more), `cue` the wanted name; `wantedText` is nil when the status line was empty. The problems, in this order:
    /// "<name>: the refusal's cue was not delivered: <cues>" when `cues` did not grow by exactly one or its last is
    /// not `cue`, and "<name>: the stale tick shows no text" when `shownText` is not `wantedText`; empty when both
    /// hold. Cost: O(length of the texts). Deterministic.
    public static func staleProblems(name: String, cues: [String], cuesBefore: Int, cue: String,
                                     shownText: String?, wantedText: String?) -> [String] {
        var problems: [String] = []
        if !(cues.count == cuesBefore + 1 && cues.last == cue) {
            problems.append("\(name): the refusal's cue was not delivered: \(cues)")
        }
        if shownText != wantedText { problems.append("\(name): the stale tick shows no text") }
        return problems
    }
}
