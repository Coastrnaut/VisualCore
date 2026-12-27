// PuzzleSession.swift — the game-independent state and rules of a round-three level puzzle's experience core
// (feature R03-G04-08, T-R03G0408-031, convergence; lifted from Prism Symphony's R03-G03-08 core, which Harmonic
// Archipelago would otherwise copy line for line). `PuzzleMoveResult.init(_:_:reason:solved:)` (R03-G08-08 L1) maps a
// play's `Result` to the move result, lifted from six games' identical `perform(_:on:)` bodies.
//
// A session holds the open level and its play, the progress, the kept solutions, the guide settings, the aided flag,
// the hint ladder, the watching state, the count of kept solutions dropped at the last restore and the trace of the
// current play. Its `apply` takes an action already validated against the game's declared controls and whole-number
// values, and carries out the tail controls of `PuzzleCoreParts.tailControls` and, for a game that declares them, the
// guide-record controls of `PuzzleCoreParts.guideControls` (feature R03-G16-08 T-R03G1608-006, lift L2):
//   a play action (the game's `playAction`)  refused `<prefix>.watching` while watching; the play's own refusal as
//                                            `<prefix>.<reason>`; accepted moves are traced; a move other than a
//                                            commit resets the hint ladder; a solving commit records the solve
//                                            (unaided only when the play is unaided) and keeps the traced solution
//                                            when it verifies and spends fewer moves than the one kept
//   settings.tutorial, settings.clues        always allowed (also while watching)
//   level.open n                             `<prefix>.watching` while watching; `<prefix>.locked` when level n is not
//                                            open; else a fresh, unaided play with a new trace and hint ladder
//   hint.next                                `<prefix>.watching` while watching; else the ladder advances and the
//                                            play becomes aided at its top
//   watch.start n                            `<prefix>.no-solution` without a kept solution of level n
//   watch.step                               `<prefix>.no-solution` when not watching; `<prefix>.watch-end` past the
//                                            end; the play's refusal as `<prefix>.<reason>`
//   watch.stop                               `<prefix>.no-solution` when not watching; else back to the play left
//   guide.card                               `<prefix>.watching` while watching; else the open level's idea card is
//                                            recorded as seen while the tutorial setting is on (nothing to record is
//                                            accepted)
//   guide.step n                             `<prefix>.watching` while watching; else the stored tutorial step
//                                            becomes the larger of itself and n
// Watching never changes the play, the progress or the kept solutions. Every refusal leaves the session unchanged.
// The digest is the domain, the level id, the play fingerprint, the aided flag, the progress digest and the kept
// solutions; never the settings, the hint level, the watching state, the trace, the dropped count or a tier.
import Foundation
import VisualCorePersistence
import VisualCoreSimulation

/// What one play action did, as a ``PuzzleSessionGame`` reports it.
public enum PuzzleMoveResult: Sendable, Equatable {
    /// The play refused the action with this reason (its raw value, for example "staleTick"); nothing changed.
    case rejected(String)
    /// The action was carried out and was not a commit.
    case moved
    /// The action was a commit and was carried out; `solved` tells whether the play is now solved.
    case committed(solved: Bool)
}

extension PuzzleMoveResult {
    /// The move result of `action` from the play's `result` (feature R03-G08-08 L1, lifted from the identical
    /// `perform(_:on:)` body of six round-three games): a failure is `.rejected(reason(failure))`; a carried-out
    /// action whose `traceKind` is `.commit` is `.committed(solved: solved(state))`; any other carried-out action is
    /// `.moved`. `reason` is called only for a failure and `solved` only for a carried-out commit.
    ///
    /// Cost: O(1) plus the two closures. Deterministic; never traps.
    public init<Action: TraceableAction, State, Failure: Error>(
        _ action: Action, _ result: Result<State, Failure>,
        reason: (Failure) -> String, solved: (State) -> Bool
    ) {
        switch result {
        case .failure(let failure):
            self = .rejected(reason(failure))
        case .success(let state):
            self = action.traceKind == .commit ? .committed(solved: solved(state)) : .moved
        }
    }
}

/// How a play has ended, if it has.
public enum PuzzleEnd: Sendable, Equatable {
    /// The level is solved.
    case solved
    /// The play cannot be continued (for example no moves left).
    case failed
}

/// A ``PuzzleGame`` whose play a ``PuzzleSession`` can drive: how an action is carried out and how a state reads.
///
/// Every member is pure and deterministic.
public protocol PuzzleSessionGame: PuzzleGame {
    /// Carries out `action` on `play` and reports what it did; a refusal leaves `play` unchanged.
    static func perform(_ action: Action, on play: inout Play) -> PuzzleMoveResult
    /// How `state` has ended, or nil while it can still be played. Cost: O(1).
    static func end(of state: State) -> PuzzleEnd?
    /// The moves `state` has spent. Cost: O(1).
    static func movesSpent(_ state: State) -> Int
    /// The fingerprint of `state` as the game defines it (level, settings, moves and status; a game may leave out the
    /// last tick, which is input bookkeeping). Cost: O(state size).
    static func fingerprint(_ state: State) -> String
}

/// The game-independent state and rules of a round-three level puzzle's experience core (see the file header).
///
/// Cost: O(1) per action plus the game's own play and, on a solve, one replay of at most 64 actions. Deterministic.
public struct PuzzleSession<Game: PuzzleSessionGame>: Sendable {
    /// The game's rule refusal codes.
    public typealias Rule = PuzzleRuleCode<Game.Codes>
    /// A watching of one kept solution on a copy of its level's play.
    public typealias Watching = PuzzleWatching<Game.Action, Game.Play>

    /// The bundled catalog.
    public let catalog: Game.Catalog
    /// The open level id.
    public private(set) var levelID: String
    /// The play of the open level.
    public private(set) var play: Game.Play
    /// The progress value.
    public private(set) var progress: LevelProgress<Game.Rules>
    /// The kept solutions, sorted by level id.
    public private(set) var kept: [KeptSolution<Game.Action>]
    /// The tutorial and clue settings.
    public private(set) var settings: GuideSettings
    /// Whether the current play is aided (the hint ladder reached its top in it).
    public private(set) var aided: Bool
    /// The hint ladder of the current play.
    public private(set) var ladder: HintLadder
    /// The watching state, or nil when not watching.
    public private(set) var watchState: Watching?
    /// The kept solutions dropped at the last restore.
    public private(set) var dropped: Int
    /// The trace of the current play's accepted actions.
    public private(set) var trace: ActionTrace<Game.Action>

    /// A session of the given values, with a new hint ladder and trace and not watching. Values are not checked.
    /// Cost: O(1).
    public init(catalog: Game.Catalog, levelID: String, play: Game.Play, aided: Bool,
                progress: LevelProgress<Game.Rules>, kept: [KeptSolution<Game.Action>], settings: GuideSettings,
                dropped: Int) {
        self.catalog = catalog
        self.levelID = levelID
        self.play = play
        self.progress = progress
        self.kept = kept
        self.settings = settings
        self.aided = aided
        self.ladder = HintLadder()
        self.watchState = nil
        self.dropped = dropped
        self.trace = ActionTrace<Game.Action>()
    }

    /// The opening session of `catalog`: level 1 at its start, a fresh progress, no kept solutions, the standard
    /// settings; nil when the catalog has no level 1. Cost: one catalog lookup.
    public static func opening(catalog: Game.Catalog) -> PuzzleSession<Game>? {
        let id: String = LevelProgress<Game.Rules>.id(of: 1)
        guard let level = Game.level(id, in: catalog) else { return nil }
        return PuzzleSession<Game>(catalog: catalog, levelID: id, play: Game.freshPlay(level), aided: false,
                                   progress: LevelProgress<Game.Rules>.fresh, kept: [],
                                   settings: GuideSettings.standard, dropped: 0)
    }

    /// The session stored in `payload` (a schema 2 save), decoded with ``PuzzleSave/decodeReconciling(_:catalog:)``
    /// against the bundled catalog; kept solutions that no longer solve are dropped and counted.
    ///
    /// Cost: as the reconciling decode.
    /// - Throws: the catalog's own error, or the save's `PuzzleSaveRefusal<Game.Codes>`.
    public static func restore(payload: Data) throws -> PuzzleSession<Game> {
        let catalog: Game.Catalog = try Game.loadCatalog()
        let decoded: (save: PuzzleSave<Game>, dropped: Int) =
            try PuzzleSave<Game>.decodeReconciling(payload, catalog: catalog)
        let save: PuzzleSave<Game> = decoded.save
        guard let level = Game.level(save.level, in: catalog) else {
            throw PuzzleSaveRefusal<Game.Codes>.unknownLevel(save.level)
        }
        guard let play = Game.restoredPlay(level, save.play) else { throw PuzzleSaveRefusal<Game.Codes>.invalidPlay }
        return PuzzleSession<Game>(catalog: catalog, levelID: save.level, play: play, aided: save.aided,
                                   progress: save.progress, kept: save.kept, settings: save.settings,
                                   dropped: decoded.dropped)
    }

    // MARK: Read-only views

    /// The saved state of the session (the play left, when watching). Cost: O(k log k).
    public var save: PuzzleSave<Game> {
        PuzzleSave<Game>(level: levelID, play: Game.state(of: play), aided: aided, progress: progress, kept: kept,
                         settings: settings)
    }

    /// The current state of the play (the play left, when watching). Cost: O(1).
    public var playState: Game.State { Game.state(of: play) }

    /// The hint level shown in the current play (0 … 3). Cost: O(1).
    public var hintLevel: Int { ladder.level }

    /// The watching position (the actions applied and their count), or nil when not watching. Cost: O(1).
    public var watchPosition: (step: Int, count: Int)? {
        guard let watching = watchState else { return nil }
        return (step: watching.index, count: watching.count)
    }

    /// "Step p of n" while watching, or nil. Cost: O(1).
    public var watchText: String? { watchState?.text }

    /// What a presenter shows (T-R03G0410-036): the level and state of the watched copy while watching, else of the
    /// play, and whether it is the watched copy. Cost: O(1).
    public var shown: (level: Game.Level, state: Game.State, watching: Bool) {
        if let watching = watchState { return (Game.level(of: watching.play), Game.state(of: watching.play), true) }
        return (Game.level(of: play), playState, false)
    }

    /// The kept solution of level `id`, or nil. Cost: O(k).
    public func keptSolution(level id: String) -> KeptSolution<Game.Action>? {
        kept.first { (solution: KeptSolution<Game.Action>) -> Bool in solution.level == id }
    }

    /// The outcome of the current play: "level-solved" or "level-failed" (`PuzzleCoreParts`), or nil while it can
    /// still be played. Cost: O(1).
    public var outcome: ExperienceOutcome? {
        switch Game.end(of: Game.state(of: play)) {
        case .solved: ExperienceOutcome(code: PuzzleCoreParts.solvedCode)
        case .failed: ExperienceOutcome(code: PuzzleCoreParts.failedCode)
        case nil: nil
        }
    }

    /// Writes the session digest: `domain`, the level id, the play fingerprint, the aided flag, the progress digest
    /// and the kept solutions (`DigestBuilder.addKept`). Cost: O(save size).
    public func writeDigest(domain: String, into builder: inout DigestBuilder) {
        builder.add(domain)
        builder.add(levelID)
        builder.add(Game.fingerprint(Game.state(of: play)))
        builder.add(aided)
        builder.add(progress.digest)
        builder.addKept(kept)
    }

    // MARK: Actions

    /// Carries out one experience action: refused as the input check refuses it when it does not match `controls`
    /// (the core's declared controls), `<prefix>.not-whole` when a value is not a whole number
    /// (`PuzzleCoreParts.whole`), else ``apply(control:values:move:)`` with the play action `playAction` reads from
    /// the control, its whole values and the action's step (nil for a control that is not a play control), and an
    /// unknown control when the session does not know the control. Every refusal leaves the session unchanged.
    /// Cost: O(values) plus ``apply(control:values:move:)``.
    public mutating func apply(_ action: ExperienceAction, controls: [ExperienceControl],
                               playAction: (String, [Int], Int) -> Game.Action?) -> ActionResult {
        if let refusal = ExperienceInput.validate(control: action.control, values: action.values, controls: controls) {
            return .rejected(refusal)
        }
        var values: [Int] = []
        for value in action.values {
            guard let whole = PuzzleCoreParts.whole(value) else { return PuzzleCoreParts.refuse(Rule.notWhole) }
            values.append(whole)
        }
        let move: Game.Action? = playAction(action.control, values, action.step)
        return apply(control: action.control, values: values, move: move) ?? .rejected(.unknownControl(action.control))
    }

    /// Carries out one action of the tail or guide-record controls (see the file header). `values` are the action's
    /// whole-number values, already checked against the declared controls; `move` is the play action the game reads
    /// from the control, or nil when the control is not a play control. Returns nil for a control the session does
    /// not know (the core refuses it as unknown). Cost: O(1) plus the game's play.
    public mutating func apply(control: String, values: [Int], move: Game.Action?) -> ActionResult? {
        if let move {
            guard watchState == nil else { return PuzzleCoreParts.refuse(Rule.watching) }
            return applyPlay(move)
        }
        if let value = values.first,
           PuzzleCoreParts.applyGuideSetting(control: control, value: value, to: &settings) {
            return .accepted
        }
        switch control {
        case "level.open":
            guard watchState == nil else { return PuzzleCoreParts.refuse(Rule.watching) }
            return openLevel(number: values[0])
        case "hint.next":
            guard watchState == nil else { return PuzzleCoreParts.refuse(Rule.watching) }
            ladder = ladder.advanced()
            aided = aided || ladder.aided
            return .accepted
        case "watch.start":
            return startWatching(number: values[0])
        case "watch.step":
            return stepWatching()
        case "watch.stop":
            guard watchState != nil else { return PuzzleCoreParts.refuse(Rule.noSolution) }
            watchState = nil
            return .accepted
        case "guide.card":
            guard watchState == nil else { return PuzzleCoreParts.refuse(Rule.watching) }
            if settings.tutorial { progress = progress.markCardSeen(levelID) }
            return .accepted
        case "guide.step":
            guard watchState == nil else { return PuzzleCoreParts.refuse(Rule.watching) }
            progress = progress.setTutorialStep(max(values[0], progress.tutorialStep))
            return .accepted
        default:
            return nil
        }
    }

    private mutating func applyPlay(_ move: Game.Action) -> ActionResult {
        switch Game.perform(move, on: &play) {
        case .rejected(let reason):
            return PuzzleCoreParts.refuse(Rule.play(reason))
        case .moved:
            trace.record(move)
            ladder = ladder.reset()
            return .accepted
        case .committed(let solved):
            trace.record(move)
            if solved { recordSolve() }
            return .accepted
        }
    }

    private mutating func recordSolve() {
        progress = progress.recordSolve(levelID, unaided: !aided)
        guard let solution = trace.solution(level: levelID, movesSpent: Game.movesSpent(Game.state(of: play))),
              Game.verifies(solution, level: Game.level(of: play)) else { return }
        KeptSolutions.merge(solution, into: &kept)
    }

    private mutating func openLevel(number: Int) -> ActionResult {
        let id: String = LevelProgress<Game.Rules>.id(of: number)
        guard let level = Game.level(id, in: catalog), case .success(let opened) = progress.open(id) else {
            return PuzzleCoreParts.refuse(Rule.locked)
        }
        progress = opened
        levelID = id
        play = Game.freshPlay(level)
        trace = ActionTrace<Game.Action>()
        ladder = HintLadder()
        aided = false
        return .accepted
    }

    private mutating func startWatching(number: Int) -> ActionResult {
        let id: String = LevelProgress<Game.Rules>.id(of: number)
        guard let solution = keptSolution(level: id), let level = Game.level(id, in: catalog) else {
            return PuzzleCoreParts.refuse(Rule.noSolution)
        }
        watchState = Watching(watch: SolutionWatch(solution: solution), play: Game.freshPlay(level))
        return .accepted
    }

    private mutating func stepWatching() -> ActionResult {
        guard let watching = watchState else { return PuzzleCoreParts.refuse(Rule.noSolution) }
        do throws(PuzzlePlayRefusal) {
            let stepped: Watching? = try watching.stepped {
                (copy: inout Game.Play, next: Game.Action) throws(PuzzlePlayRefusal) -> Void in
                if case .rejected(let reason) = Game.perform(next, on: &copy) { throw PuzzlePlayRefusal(reason) }
            }
            guard let stepped else { return PuzzleCoreParts.refuse(Rule.watchEnd) }
            watchState = stepped
            return .accepted
        } catch {
            return PuzzleCoreParts.refuse(Rule.play(error.reason))
        }
    }
}

/// A play's refusal of a watched action, carried out of ``PuzzleWatching/stepped(apply:)``.
struct PuzzlePlayRefusal: Error {
    /// The play's reason (its raw value).
    let reason: String

    init(_ reason: String) {
        self.reason = reason
    }
}
