# Contract: HueStep, ChordKind (VisualCoreMath) and PrismSymphonyCore (R03-G03-01)

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws.

## VisualCoreMath/HueRing.swift (shared, game-free)

```swift
public struct HueGlyph: Sendable, Hashable, Codable {
    public let shape: Int                 // 0 circle, 1 triangle, 2 square, 3 diamond
    public let marks: Int                 // 1 … 3
    public var text: String { get }       // e.g. "triangle, two marks"
}
public struct HueStep: Sendable, Hashable, Codable, Comparable {
    public static let count = 12
    public static let all: [HueStep]      // 0 … 11
    public let rawValue: Int              // 0 … 11
    public init?(_ rawValue: Int)         // nil outside 0 … 11
    public init(wrapping value: Int)      // any Int, reduced to 0 … 11 (negatives too)
    public func adding(_ transfer: Int) -> HueStep        // (rawValue + transfer) mod 12, any Int transfer
    public func difference(to other: HueStep) -> Int      // signed step from self to other, −5 … 6
    public func distance(to other: HueStep) -> Int        // |difference|, 0 … 6
    public var glyph: HueGlyph { get }                    // (rawValue / 3, rawValue % 3 + 1), injective
    public var name: String { get }                       // "hue 4 (triangle, two marks)"
}
public enum ChordKind: String, Sendable, Hashable, Codable, CaseIterable {
    case major, minor, diminished, augmented, suspended, quartal
    public var intervals: [Int] { get }                   // [0,4,7] [0,3,7] [0,3,6] [0,4,8] [0,5,7] [0,5,10]
    public func steps(root: HueStep) -> [HueStep]         // root + each interval, in interval order
    public func roots(sounding steps: [HueStep]) -> [HueStep]   // sorted; [] unless 3 distinct steps match
}
```

`HueStep` and `ChordKind` are named here for the documented-API check of the game module and get rows in
`Packages/VisualCore/README.md`.

## PrismSymphonyLevel.swift

```swift
public struct SpectralPrism: Sendable, Equatable, Codable { allowed: [Int], start: Int; var isAdjustable: Bool }
public struct SpectralVoice: Sendable, Equatable, Codable { source: Int, path: [Int] }
public struct VoicePosition: Sendable, Hashable, Codable, Comparable { voice: Int, k: Int }
public struct ChordJunction: Sendable, Equatable, Codable { at: [Int], kind: ChordKind, root: Int? }
public struct NeighbourPair: Sendable, Equatable, Codable { a: VoicePosition, b: VoicePosition }

public enum PrismSymphonyError: Error, Sendable, Equatable {
    case schema(Int), id(String), prism(index: Int, reason: String), voice(index: Int, reason: String),
         junction(index: Int, reason: String), neighbour(index: Int, reason: String), budget(Int), hold(Int),
         encoding(String)
    public var reasonCode: String            // "r3-g03.schema" … "r3-g03.encoding"
}

public struct PrismSymphonyLevel: Sendable, Equatable {
    public static let schema = 1
    public static let hold = 5
    public static let voiceCount = 3
    public let id: String
    public let prisms: [SpectralPrism]
    public let voices: [SpectralVoice]
    public let junctions: [ChordJunction]
    public let neighbours: [NeighbourPair]
    public let budget: Int
    public let certifiedImpossible: Bool
    public init(id: String, prisms: [SpectralPrism], voices: [SpectralVoice], junctions: [ChordJunction],
                neighbours: [NeighbourPair], budget: Int, certifiedImpossible: Bool = false)
        throws(PrismSymphonyError)
    public var startSettings: PrismSettings { get }
    public var adjustablePrisms: [Int] { get }            // prism indices in level order
    public var impliedPairs: [NeighbourPair] { get }      // prism order; (A,B), (A,C), (B,C)
    public func encoded() -> Data                         // sorted keys, LF-terminated
    public var fingerprint: String { get }                // StableHash.sha256Hex(encoded())
    public static func decode(_ data: Data) throws(PrismSymphonyError) -> PrismSymphonyLevel
}
public struct PrismSettings: Sendable, Hashable, Codable { public var indices: [Int] }   // one per prism
```

## PrismSymphonyField.swift

```swift
public struct PrismJudgement: Sendable, Equatable {
    public let hues: [[HueStep]]              // per voice, positions 0 … path length
    public let junctionRoots: [[HueStep]]     // per junction, the roots that sound its kind (filtered by a fixed root)
    public let conflicts: [NeighbourPair]     // equal-hue pairs, listed then implied order
    public var firstUnsounded: Int? { get }
    public var isSolved: Bool { get }         // every junction sounded, no conflict
}
public enum PrismSymphonyField {
    public static func transfers(_ level: PrismSymphonyLevel, _ settings: PrismSettings) -> [Int]
    public static func hues(_ level: PrismSymphonyLevel, _ settings: PrismSettings) -> [[HueStep]]
    public static func judge(_ level: PrismSymphonyLevel, _ settings: PrismSettings) -> PrismJudgement
    public static func judgementDigest(_ level: PrismSymphonyLevel) -> String?  // ≤ 4,096 settings, else nil
}
```

`judgementDigest` enumerates every setting of the level (the product of the allowed-list lengths, in odometer order
with the last prism fastest) and returns nil above 4,096 settings, so it is bounded and used only on small levels:
`public static func judgementDigest(_ level: PrismSymphonyLevel) -> String?`.

## PrismSymphonyPlay.swift

```swift
public enum PrismBlock: Sendable, Equatable { case unsoundedChord(junction: Int), conflict(NeighbourPair) }
public enum PrismFailure: Sendable, Equatable { case noMovesLeft, impossible }
public enum PrismStatus: Sendable, Equatable { case playing, solved, blocked(PrismBlock), failed(PrismFailure) }

public enum PrismSymphonyAction: Sendable, Equatable, Codable {
    case turn(prism: Int, by: Int, tick: Int), set(prism: Int, index: Int, tick: Int)
    case undo(tick: Int), redo(tick: Int), restart(tick: Int), commit(tick: Int)
    public var tick: Int { get }
}
public enum RejectReason: String, Sendable, Codable { case unknownControl, fixedPrism, indexOutOfRange,
    invalidAmount, budgetExhausted, levelEnded, staleTick, nothingToUndo, nothingToRedo }
public enum RejectCue: String, Sendable, Codable { case shakePrism, lockPrism, flashBudget, none }
public struct ActionRejected: Error, Sendable, Equatable { public let reason: RejectReason; public let cue: RejectCue }

public struct PrismSymphonyState: Sendable, Equatable {
    public let levelFingerprint: String
    public let settings: PrismSettings
    public let movesSpent: Int
    public let lastTick: Int
    public let status: PrismStatus
    public var fingerprint: String { get }           // excludes lastTick
}
public struct PrismSymphonyPlay: Sendable {
    public let level: PrismSymphonyLevel
    public private(set) var state: PrismSymphonyState
    public init(level: PrismSymphonyLevel)
    public mutating func apply(_ action: PrismSymphonyAction) -> Result<PrismSymphonyState, ActionRejected>
}
```

### Action rules

- **Validation order:** `levelEnded` (solved or failed; undo, redo and restart stay allowed), `staleTick`,
  `unknownControl` (prism index outside the level), `fixedPrism`, `invalidAmount` (turn: `by` ≠ ±1),
  `indexOutOfRange` (set), `budgetExhausted`.
- **Turn** wraps round the allowed list and costs 1 move; **set** costs 1 move (also to the current index).
- **Commit** judges the settings: `solved`; else `failed(.noMovesLeft)` when the budget is spent, else
  `blocked(reason)`; `certifiedImpossible` levels fail with `.impossible`.
- **Undo and redo** restore snapshots including the status (`nothingToUndo`/`nothingToRedo`, cue `none`, when empty);
  **restart** returns to the start, is undoable, clears redo; an accepted turn or set clears redo.

## PrismSymphonyPuzzle.swift

```swift
public struct PrismMove: Sendable, Hashable, Codable { public let prism: Int; public let delta: Int }
public struct PrismSymphonyPuzzle: PuzzleRules {
    public typealias State = PrismSettings
    public typealias Move = PrismMove
    public let level: PrismSymphonyLevel
    public var rulesID: String { "r03-g03-prism-symphony" }
    public init(level: PrismSymphonyLevel)
    public func moves(in state: PrismSettings) -> [PrismMove]   // each adjustable prism: −1, then +1
    public func apply(_ move: PrismMove, to state: PrismSettings) -> PrismSettings?   // nil only off-list moves
    public func isSolved(_ state: PrismSettings) -> Bool       // judge(...).isSolved
}
```
