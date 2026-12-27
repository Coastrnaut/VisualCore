// PuzzleExperienceCore.swift — feature R03-G05-08 T-R03G0508-005 (agent A) (research §0, D1 L1; contracts/
// persistence.md §VisualCoreExperience). The experience core of a round-three level puzzle over a `PuzzleSession`,
// lifted from the cores of Prism Symphony, Ripple Clockwork and Harmonic Archipelago, whose members other than the
// digest domain, the game's own controls and ranges, `playAction` and the two catalog failure texts were the same
// lines (a normalised diff on 2026-12-05), so Color Alchemy Spires does not write a fourth copy.
//
// A conforming core holds a `PuzzleSession<Game>` and, if it has one, its own quality tier; it supplies the digest
// domain, its own controls (declared before the shared tail of `PuzzleCoreParts.tailControls`), the mapping from a
// control to a play action, its display name and its first level id. The extension below supplies the rest of
// `ExperienceCore` with the exact behaviour of the three cores:
//   controls        the game's controls, then `PuzzleCoreParts.tailControls(levelNumbers: 1...100, hints: true)`,
//                   then, only when the game declares `recordsGuide` true, `PuzzleCoreParts.guideControls`
//                   (`guide.card`, `guide.step`; feature R03-G16-08 T-R03G1608-006, lift L2);
//   migrations      `PuzzleSave<Game>.migrations` (schema 2, step 1 → 2);
//   prepare(seed:)  a cancellation check, `Game.loadCatalog()` (a failure is `ExperienceFailure` with the error's
//                   reason code and "<name> catalog: <error>"), then the opening session (a catalog without level 1
//                   is "<prefix>.catalog", "<name> catalog has no level <first id>"); every seed prepares the same;
//   update(step:)   nothing (the games are turn-based);
//   apply(_:)       `PuzzleSession.apply` with `controls` and `playAction`;
//   reset()         the session replaced by the opening session; nothing else of the core changes (the tier stays);
//   outcome, writeDigest(into:), snapshotPayload(), restore(payload:seed:) and the read-only views forward to the
//   session.
// A game's quality tier (`qualityTier`, `qualityTiers`, `setQualityTier(_:)`) is not part of this protocol: a settable
// tier requirement would let a caller bypass the game's clamp (analysis amendment A1).
import Foundation
import VisualCorePersistence
import VisualCoreSimulation

/// The experience core of a round-three level puzzle that wraps a ``PuzzleSession`` (see the file header).
///
/// A conforming core supplies the session, a core initializer over a session, the digest domain, its own controls,
/// the play action of a control, its display name and its first level id; every other member of ``ExperienceCore``
/// has a default implementation here. The quality tier stays with the game.
///
/// Cost: as ``PuzzleSession``. Deterministic.
public protocol PuzzleExperienceCore: ExperienceCore {
    /// The game the session drives.
    associatedtype Game: PuzzleSessionGame

    /// The shared session: level, play, progress, kept solutions, settings, aided flag, hint ladder, watching state,
    /// dropped count and trace.
    var session: PuzzleSession<Game> { get set }

    /// A core over `session`, with the game's other stored values (such as the quality tier) at their defaults.
    /// Cost: O(1).
    init(session: PuzzleSession<Game>)

    /// The digest domain, the first field of the digest (for example "r03-g03.prism-symphony.v2").
    static var digestDomain: String { get }

    /// The game's own controls, in declaration order, declared before the shared tail
    /// (`PuzzleCoreParts.tailControls(levelNumbers: 1...100, hints: true)`).
    static var gameControls: [ExperienceControl] { get }

    /// The play action of control `control` with the whole values `values` at tick `tick`, or nil for a control
    /// that is not a play control (the session then carries it out as a tail control). `values` have the count and
    /// ranges the control declares. Cost: O(1). Deterministic.
    static func playAction(_ control: String, _ values: [Int], tick: Int) -> Game.Action?

    /// The game's name in the catalog failure texts, for example "Prism Symphony".
    static var displayName: String { get }

    /// The id of the catalog's first level in the catalog failure text, for example "ps-001".
    static var firstLevelID: String { get }

    /// Whether the game declares `guide.card` and `guide.step` and so stores the seen idea cards and the tutorial
    /// step in its progress. Default: false (the control list is then exactly the game's controls and the tail).
    /// Cost: O(1). Deterministic.
    static var recordsGuide: Bool { get }
}

extension PuzzleExperienceCore {
    // MARK: Contract

    /// False: a game opts in by declaring its own value. Cost: O(1). Deterministic.
    public static var recordsGuide: Bool { false }

    /// The game's controls (``gameControls``), then the shared tail
    /// (`PuzzleCoreParts.tailControls(levelNumbers: 1...100, hints: true)`) and, when ``recordsGuide``, the two
    /// guide-record controls (`PuzzleCoreParts.guideControls(finishedStep:)`). Cost: O(controls). Deterministic.
    public static var controls: [ExperienceControl] {
        let shared: [ExperienceControl] = gameControls
            + PuzzleCoreParts.tailControls(levelNumbers: 1...100, hints: true)
        return recordsGuide ? shared + PuzzleCoreParts.guideControls(finishedStep: Game.Rules.finishedStep) : shared
    }

    /// The migration chain: version 2, step 1 → 2 (``PuzzleSave/migrations``).
    public static var migrations: MigrationChain { PuzzleSave<Game>.migrations }

    /// Prepares the opening session over the bundled catalog: level 1 fresh, fresh progress, no kept solutions, the
    /// standard settings, a new ladder, not aided. Every seed prepares the same state.
    ///
    /// - Throws: `CancellationError`; an `ExperienceFailure` with the catalog error's reason code (when it is a
    ///   ``ReasonCodedError``, else "<prefix>.catalog") and the message "<name> catalog: <error>" when the bundled
    ///   catalog does not load; an `ExperienceFailure` "<prefix>.catalog" with the message "<name> catalog has no
    ///   level <first id>" when it has no first level.
    /// Cost: the catalog load (once per process) and one level lookup.
    public static func prepare(seed: UInt64) async throws -> Self {
        try Task.checkCancellation()
        let catalog: Game.Catalog
        do {
            catalog = try Game.loadCatalog()
        } catch {
            let code: String = (error as? any ReasonCodedError)?.reasonCode ?? Game.Codes.codePrefix + ".catalog"
            throw ExperienceFailure(code: code, message: "\(displayName) catalog: \(error)")
        }
        guard let session = PuzzleSession<Game>.opening(catalog: catalog) else {
            throw ExperienceFailure(code: Game.Codes.codePrefix + ".catalog",
                                    message: "\(displayName) catalog has no level \(firstLevelID)")
        }
        return Self(session: session)
    }

    /// Does nothing: the game is turn-based and its state changes only by actions.
    public mutating func update(step: Int) {}

    /// Applies one action: the declared-control check against ``controls``, the whole-number check, then the shared
    /// session (`PuzzleSession.apply`) with ``playAction(_:_:tick:)``. A refused action changes nothing.
    /// Cost: as `PuzzleSession.apply` plus O(controls).
    public mutating func apply(_ action: ExperienceAction) -> ActionResult {
        session.apply(action, controls: Self.controls,
                      playAction: { (control: String, values: [Int], tick: Int) -> Game.Action? in
                          Self.playAction(control, values, tick: tick)
                      })
    }

    /// Returns to the preparation: the session becomes the opening session of its catalog (level 1 fresh, fresh
    /// progress, no kept solutions, standard settings, a new ladder, not aided, not watching, no dropped count).
    /// Nothing else of the core changes, so the game's quality tier is kept. Cost: one level lookup.
    public mutating func reset() {
        guard let fresh = PuzzleSession<Game>.opening(catalog: session.catalog) else { return }
        session = fresh
    }

    /// `level-solved` while the play is solved, `level-failed` while it has failed, else nil.
    public var outcome: ExperienceOutcome? { session.outcome }

    /// Writes the digest fields: ``digestDomain``, the level id, the play fingerprint, the aided flag, the progress
    /// digest and the kept solutions (`DigestBuilder.addKept`). Never the settings, the ladder level, the watching
    /// state, the trace, the dropped count or the quality tier. Cost: O(save size).
    public func writeDigest(into builder: inout DigestBuilder) throws(DigestError) {
        session.writeDigest(domain: Self.digestDomain, into: &builder)
    }

    /// The canonical save bytes, ``PuzzleSave/encoded()`` of ``save`` (the play left when watching).
    public func snapshotPayload() throws -> Data {
        save.encoded()
    }

    /// Restores a schema 2 payload through ``PuzzleSession/restore(payload:)``: kept solutions that fail their checks
    /// are dropped and counted in ``dropped``; the undo history and the trace start empty, the ladder at level 0 with
    /// the saved aided flag, and watching is off. The game's other stored values take their defaults.
    ///
    /// - Throws: the save's `PuzzleSaveRefusal<Game.Codes>`, or the catalog's own error.
    public static func restore(payload: Data, seed: UInt64) throws -> Self {
        let session: PuzzleSession<Game> = try PuzzleSession<Game>.restore(payload: payload)
        return Self(session: session)
    }

    // MARK: Read-only views

    /// The open level id.
    public var levelID: String { session.levelID }
    /// The play of the open level.
    public var play: Game.Play { session.play }
    /// The progress.
    public var progress: LevelProgress<Game.Rules> { session.progress }
    /// The kept solutions, sorted by level id.
    public var kept: [KeptSolution<Game.Action>] { session.kept }
    /// The tutorial and clue settings.
    public var settings: GuideSettings { session.settings }
    /// Whether the current play is aided: the saved flag or-ed with the ladder's mark after each `hint.next`; cleared
    /// only by `level.open`. Saved as `play.aided` and digested.
    public var aided: Bool { session.aided }
    /// The hint ladder of the current play (its level is presentation: not saved, not digested, 0 after a restore).
    public var ladder: HintLadder { session.ladder }
    /// The watching mode, or nil in play mode.
    public var watchState: PuzzleSession<Game>.Watching? { session.watchState }

    /// What the presenter shows: the watched copy's level and state while watching, else the play's, and whether it
    /// is the watched copy (``PuzzleSession/shown``). Cost: O(1).
    public var shown: (level: Game.Level, state: Game.State, watching: Bool) { session.shown }
    /// The kept solutions dropped by the restore that made this core (diagnostics; not digested, not saved).
    public var dropped: Int { session.dropped }

    /// The saved state of this core: the play left when watching, never the watching position or the ladder level.
    public var save: PuzzleSave<Game> { session.save }

    /// The current play state.
    public var playState: Game.State { session.playState }

    /// The hint ladder's level, 0 … 3 (0 after an opening, a restore and every accepted move other than a commit).
    public var hintLevel: Int { session.hintLevel }

    /// The watching position: actions applied and the solution's action count ("Step p of n"), or nil.
    public var watchPosition: (step: Int, count: Int)? { session.watchPosition }

    /// The watching value the UI shows and VoiceOver reads, "Step p of n" (p actions applied of the solution's n), or
    /// nil when not watching.
    public var watchText: String? { session.watchText }

    /// The kept solution of level `id`, or nil. Cost: O(kept).
    public func keptSolution(level id: String) -> KeptSolution<Game.Action>? {
        session.keptSolution(level: id)
    }
}
