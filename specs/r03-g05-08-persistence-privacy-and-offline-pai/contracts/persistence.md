# Contract: persistence (R03-G05-08)

These are proposals until built. The order is: the shared additions (VisualCore), Color Alchemy Spires, then the
Prism, Ripple and Archipelago adoption.

```swift
// VisualCoreSimulation — KeptSolutions (additions, research D1 L2)
extension KeptSolutions {
    /// The id equals `levelID`, 1 … maxActions actions, `apply` accepts every action on `fresh()`, and
    /// `solvedMoves(play)` (nil unless solved) equals `solution.moves`.
    public static func verifies<A: TraceableAction, P>(_ solution: KeptSolution<A>, levelID: String,
        fresh: () -> P, apply: (inout P, A) -> Bool, solvedMoves: (P) -> Int?) -> Bool
    /// A level map from `levels` (catalog order, first id wins), then `reconcile(_:verifies:)`: a solution whose level
    /// is unknown or that does not verify is dropped and counted.
    public static func reconcile<A: TraceableAction, L>(_ kept: [KeptSolution<A>], levels: [(id: String, level: L)],
        verifies: (KeptSolution<A>, L) -> Bool) -> (kept: [KeptSolution<A>], dropped: Int)
}

// VisualCoreSimulation — PlayRestoreCheck.swift (new, L3)
public enum PlayRestoreCheck: Sendable, Equatable { case valid, invalidPlay, statusMismatch }

// VisualCoreSimulation — ReasonCodedError.swift (new, implement round 1): lets the defaulted prepare read a catalog
// error's code from an untyped throw; each game's curriculum error conforms (unknown errors: "<prefix>.catalog").
public protocol ReasonCodedError: Error { var reasonCode: String { get } }

// VisualCoreExperience — PuzzleSaveRefusal (addition, L3)
extension PuzzleSaveRefusal {
    /// Returns for `.valid`; throws `invalidPlay` or `statusMismatch` otherwise.
    public static func check(_ verdict: PlayRestoreCheck) throws(PuzzleSaveRefusal<G>)
}

// VisualCoreExperience — PuzzleExperienceCore.swift (new, L1)
public protocol PuzzleExperienceCore: ExperienceCore {
    associatedtype Game: PuzzleSessionGame
    var session: PuzzleSession<Game> { get set }
    init(session: PuzzleSession<Game>)
    static var digestDomain: String { get }
    static var gameControls: [ExperienceControl] { get }        // before the shared tail
    static func playAction(_ control: String, _ values: [Int], tick: Int) -> Game.Action?
    static var displayName: String { get }                      // "Color Alchemy Spires"
    static var firstLevelID: String { get }                     // "cas-001"
}
extension PuzzleExperienceCore {
    // ExperienceCore defaults: controls (gameControls + tailControls(1…100, hints: true)), migrations, prepare(seed:),
    // update(step:), apply(_:), reset() (a fresh opening session; the quality tier is untouched), outcome,
    // writeDigest(into:), snapshotPayload(), restore(payload:seed:).
    // Views: levelID, play, progress, kept, settings, aided, ladder, watchState, shown, dropped, save, playState,
    // hintLevel, watchPosition, watchText, keptSolution(level:).
}
// Each game keeps qualityTier, qualityTiers and setQualityTier(_:) (four lines; a public settable tier would let a
// caller bypass the clamp).

// ColorAlchemySpiresCore — ColorAlchemySpiresSolutions.swift (new), ColorAlchemySpiresPlay.swift (edit)
extension ColorAlchemySpiresAction: TraceableAction
public typealias SpireKeptSolution = KeptSolution<ColorAlchemySpiresAction>
public typealias SpireTrace = ActionTrace<ColorAlchemySpiresAction>
public enum SpireSolutions {
    public static func verifies(_ solution: SpireKeptSolution, level: ColorAlchemySpiresLevel) -> Bool
    public static func reconcile(_ kept: [SpireKeptSolution], catalog: SpireCurriculum)
        -> (kept: [SpireKeptSolution], dropped: Int)
}
extension ColorAlchemySpiresPlay {
    public static func committedStatus(level: ColorAlchemySpiresLevel, stacks: SpireStacks, movesSpent: Int)
        -> SpireStatus                                          // the commit rule, now shared by apply and the check
    public static func restoreCheck(level: ColorAlchemySpiresLevel, state: ColorAlchemySpiresState)
        -> PlayRestoreCheck                                     // research D3
    public init?(level: ColorAlchemySpiresLevel, restoring state: ColorAlchemySpiresState)
}
extension SpireStatus {
    public init?(canonicalText: String)                         // exact inverse of canonicalText; nil otherwise
}

// ColorAlchemySpiresScene — ColorAlchemySpiresSave.swift, ColorAlchemySpiresExperienceCore.swift (new)
public enum SpireCodes: PuzzleCodePrefix { public static var codePrefix: String }         // "r03-g05"
public typealias SpireSaveRefusal = PuzzleSaveRefusal<SpireCodes>
public enum ColorAlchemySpiresGame: PuzzleSessionGame { … }    // play keys aided, lastTick, movesSpent, stacks,
                                                                // status
public typealias ColorAlchemySpiresSave = PuzzleSave<ColorAlchemySpiresGame>
public typealias SpireWatching = PuzzleWatching<ColorAlchemySpiresAction, ColorAlchemySpiresPlay>
public struct ColorAlchemySpiresExperienceCore: PuzzleExperienceCore {
    public static let digestDomain: String                     // "r03-g05.color-alchemy-spires.v2"
    public static let schemaVersion: Int                       // 2
    public static let levelNumbers: ClosedRange<Int>           // 1…100
    public static let cellRange: ClosedRange<Int>              // 0…35
    public static let kindRange: ClosedRange<Int>              // 0…5
    public static let actionIDs: [String]                      // the 13 ids in declaration order (research D6)
    public static var qualityTiers: Int { get }                // 4, the R03-G05-05 look table
    public private(set) var qualityTier: Int
}
```

Adoption (research D1):

- Prism, Ripple and Archipelago: their experience cores conform to `PuzzleExperienceCore` and keep only their
  constants, `gameControls`, `playAction`, the two texts and the quality tier; their `<Game>Solutions.verifies` and
  `reconcile` call `KeptSolutions.verifies` and `reconcile(_:levels:verifies:)`; their restore enums become
  typealiases of `PlayRestoreCheck` and their `state(from:level:)` calls `PuzzleSaveRefusal.check`. Every byte,
  digest, code, control list and public name stays the same.
- Helix: untouched (its own core, research D1).
