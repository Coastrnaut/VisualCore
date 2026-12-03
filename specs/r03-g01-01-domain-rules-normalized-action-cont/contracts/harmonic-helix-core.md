# Contract: HarmonicHelixCore (R03-G01-01)

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws.

## HarmonicHelixLevel.swift

```swift
public struct GridPoint: Sendable, Hashable, Codable { public let x, y, z: Int; public init(x: Int, y: Int, z: Int) }
public struct HelixSpiral: Sendable, Equatable, Codable { x: [Harmonic], y: [Harmonic], rise: Int, samples: Int }
public enum HelixAxis: String, Sendable, Codable { case x, y }
public struct HelixDial: Sendable, Equatable, Codable { spiral: Int, axis: HelixAxis, harmonic: Int, steps: Int, start: Int }
public struct HelixRing: Sendable, Equatable, Codable { spiral: Int, order: Int, centre: GridPoint, radius: Int }
public struct HelixVolume: Sendable, Equatable, Codable { a: GridPoint, b: GridPoint, radius: Int }

public enum HarmonicHelixError: Error, Sendable, Equatable {
    case schema(Int), id(String), spiral(index: Int, reason: String), harmonic(spiral: Int, reason: String),
         dial(index: Int, reason: String), ring(index: Int, reason: String), volume(index: Int, reason: String),
         budget(Int), spin(Int), encoding(String)
    public var reasonCode: String           // "r3-g01.schema" … "r3-g01.encoding"
}

public struct HarmonicHelixLevel: Sendable, Equatable {
    public static let schema = 1
    public static let gridPerUnit = 1_024
    public static let hold = 6
    public let id: String
    public let spirals: [HelixSpiral]
    public let dials: [HelixDial]
    public let rings: [HelixRing]
    public let volumes: [HelixVolume]
    public let budget: Int
    public let spin: Int
    public let certifiedImpossible: Bool
    public init(id: String, spirals: [HelixSpiral], dials: [HelixDial], rings: [HelixRing], volumes: [HelixVolume],
                budget: Int, spin: Int, certifiedImpossible: Bool = false) throws(HarmonicHelixError)
    public func encoded() -> Data                    // sorted keys, LF-terminated
    public var fingerprint: String { get }           // StableHash.sha256Hex(encoded())
    public static func decode(_ data: Data) throws(HarmonicHelixError) -> HarmonicHelixLevel
}
```

Validation order: schema, id, spirals (count; then per spiral: rise, samples, harmonics), dials, rings, volumes,
budget, spin. The first bad value throws.

## HarmonicHelixField.swift

```swift
public struct HelixJudgement: Sendable, Equatable {
    public let ringPasses: [[Bool]]                  // per spiral, per ring order, at the first failing or last tick
    public let inOrder: [Bool]
    public let volumeContact: HelixContact?          // first contact in the order spiral, segment, volume
    public let holdTicks: Int                        // consecutive ticks from 0 that satisfy everything (0 … hold)
    public var isSolved: Bool { get }                // holdTicks == HarmonicHelixLevel.hold
}
public struct HelixContact: Sendable, Equatable { public let spiral, segment, volume: Int }

public enum HarmonicHelixField {
    public static func phase(of dial: HelixDial, step: Int) -> Int          // step · 65,536 / steps
    public static func samples(_ level: HarmonicHelixLevel, spiral: Int, steps: [Int], spinTick: Int) -> [GridPoint]
    public static func judge(_ level: HarmonicHelixLevel, steps: [Int]) -> HelixJudgement
    public static func traceHash(_ level: HarmonicHelixLevel, steps: [Int]) -> String  // all spirals, ticks 0…hold−1
}
```

## HarmonicHelixPlay.swift

```swift
public enum HelixBlock: Sendable, Equatable { case ringMissed(spiral: Int, order: Int), outOfOrder(spiral: Int),
                                              volume(HelixContact), heldOnly(Int) }
public enum HelixFailure: Sendable, Equatable { case noMovesLeft, impossible }
public enum HelixStatus: Sendable, Equatable { case playing, solved, blocked(HelixBlock), failed(HelixFailure) }

public enum HarmonicHelixAction: Sendable, Equatable, Codable {
    case turn(dial: Int, by: Int, tick: Int), set(dial: Int, step: Int, tick: Int)
    case undo(tick: Int), redo(tick: Int), restart(tick: Int), commit(tick: Int)
}
public enum RejectReason: String, Sendable, Codable { case unknownDial, stepOutOfRange, budgetExhausted, levelEnded,
                                                      staleTick, nothingToUndo, nothingToRedo, invalidAmount }
public enum RejectCue: String, Sendable, Codable { case shakeDial, flashBudget, none }
public struct ActionRejected: Error, Sendable, Equatable { public let reason: RejectReason; public let cue: RejectCue }

public struct HarmonicHelixState: Sendable, Equatable, Codable {
    public let levelFingerprint: String
    public let steps: [Int]
    public let movesSpent: Int
    public let lastTick: Int
    public let status: HelixStatus
    public var fingerprint: String { get }
}

public struct HarmonicHelixPlay: Sendable {
    public let level: HarmonicHelixLevel
    public private(set) var state: HarmonicHelixState
    public init(level: HarmonicHelixLevel)
    public mutating func apply(_ action: HarmonicHelixAction) -> Result<HarmonicHelixState, ActionRejected>
}
```

### Action rules

- **Validation order:** `levelEnded` (status solved or failed; undo, redo and restart remain allowed), then
  `staleTick`, then `unknownDial`, then `invalidAmount` (`by` == 0 or |by| > steps), then `stepOutOfRange` (for set),
  then `budgetExhausted`.
- **Turn:** wraps modulo `steps`.
- **Commit:** judges the dials. The status becomes `solved`, `blocked`, or `failed(.noMovesLeft)` when the budget is
  spent and the dials do not solve. A level with `certifiedImpossible` fails with `failed(.impossible)` on commit.
- **Undo and redo:** they restore snapshots, including the status.
- **Restart:** returns to the start and clears redo. It is undoable.

## HarmonicHelixPuzzle.swift

```swift
public struct HelixMove: Sendable, Hashable, Codable { public let dial: Int; public let delta: Int }
public struct HarmonicHelixPuzzle: PuzzleRules {
    public typealias State = [Int]                  // dial steps
    public typealias Move = HelixMove
    public let level: HarmonicHelixLevel
    public var rulesID: String { "r03-g01-harmonic-helix" }
    public init(level: HarmonicHelixLevel)
    public func moves(in state: [Int]) -> [HelixMove]   // for d in 0..<dials: (+1), (−1)
    public func apply(_ move: HelixMove, to state: [Int]) -> [Int]?
    public func isSolved(_ state: [Int]) -> Bool        // judge(...).isSolved
}
```
