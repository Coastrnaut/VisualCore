# Contract: RippleClockworkCore (R03-G02-01)

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws.

## RippleClockworkLevel.swift

```swift
public struct GridPoint: Sendable, Hashable, Codable { public let x, y, z: Int; public init(x: Int, y: Int, z: Int) }
public struct ClockGear: Sendable, Equatable, Codable { radius: Int, lift: Int, ratio: Int, phase: Int }
public struct PhaseDial: Sendable, Equatable, Codable { gear: Int, steps: Int, start: Int }
public struct RatioSelector: Sendable, Equatable, Codable { gear: Int, allowed: [Int], start: Int }
public struct ClockNode: Sendable, Equatable, Codable { order: Int, centre: GridPoint, radius: Int, tick: Int }
public struct ClockVolume: Sendable, Equatable, Codable { a: GridPoint, b: GridPoint, radius: Int }

public enum RippleClockworkError: Error, Sendable, Equatable {
    case schema(Int), id(String), gear(index: Int, reason: String), dial(index: Int, reason: String),
         ratio(index: Int, reason: String), controls, node(index: Int, reason: String),
         volume(index: Int, reason: String), budget(Int), hold(Int), encoding(String)
    public var reasonCode: String            // "r3-g02.schema" … "r3-g02.encoding"
}

public struct RippleClockworkLevel: Sendable, Equatable {
    public static let schema = 1
    public static let gridPerUnit = 1_024
    public static let cycle = 512
    public static let hold = 5
    public let id: String
    public let gears: [ClockGear]
    public let dials: [PhaseDial]
    public let ratios: [RatioSelector]
    public let nodes: [ClockNode]
    public let volumes: [ClockVolume]
    public let budget: Int
    public let certifiedImpossible: Bool
    public init(id: String, gears: [ClockGear], dials: [PhaseDial], ratios: [RatioSelector], nodes: [ClockNode],
                volumes: [ClockVolume], budget: Int, certifiedImpossible: Bool = false) throws(RippleClockworkError)
    public var startSettings: ClockSettings { get }
    public func encoded() -> Data                         // sorted keys, LF-terminated
    public var fingerprint: String { get }                // StableHash.sha256Hex(encoded())
    public static func decode(_ data: Data) throws(RippleClockworkError) -> RippleClockworkLevel
}
public struct ClockSettings: Sendable, Hashable, Codable { public var dialSteps: [Int]; public var ratioIndices: [Int] }
```

## RippleClockworkField.swift

```swift
public struct VolumeContact: Sendable, Equatable { public let tick, subTick, volume: Int }
public struct ClockJudgement: Sendable, Equatable {
    public let nodeHolds: [Int]                       // per node, hold ticks inside (0 … 5)
    public let firstMiss: (order: Int, tick: Int)?    // first node in order not held, its first failing tick
    public let contact: VolumeContact?
    public let depth: Int                             // sub-tick depth k used (0 … 3)
    public var isSolved: Bool { get }
}
public enum RippleClockworkField {
    public static func effectiveGears(_ level: RippleClockworkLevel, _ settings: ClockSettings) -> [ClockGear]
    public static func position(_ gears: [ClockGear], tick: Int, depth: Int = 0, sub: Int = 0) -> GridPoint
    public static func cycle(_ level: RippleClockworkLevel, _ settings: ClockSettings) -> [GridPoint]   // 512
    public static func sagitta(_ gears: [ClockGear], depth: Int) -> Int                               // S_k
    public static func depth(_ gears: [ClockGear], minRadius: Int) -> Int                             // 0 … 3
    public static func judge(_ level: RippleClockworkLevel, _ settings: ClockSettings) -> ClockJudgement
    public static func traceHash(_ level: RippleClockworkLevel, _ settings: ClockSettings) -> String  // 512 positions
}
```

(`firstMiss` is a small struct in code if a tuple prevents `Equatable` synthesis.)

## RippleClockworkPlay.swift

```swift
public enum ClockBlock: Sendable, Equatable { case missedNode(order: Int, tick: Int), touchedVolume(VolumeContact) }
public enum ClockFailure: Sendable, Equatable { case noMovesLeft, impossible }
public enum ClockStatus: Sendable, Equatable { case playing, solved, blocked(ClockBlock), failed(ClockFailure) }

public enum RippleClockworkAction: Sendable, Equatable, Codable {
    case turn(dial: Int, by: Int, tick: Int), set(dial: Int, step: Int, tick: Int)
    case shift(selector: Int, by: Int, tick: Int)
    case undo(tick: Int), redo(tick: Int), restart(tick: Int), commit(tick: Int)
    public var tick: Int { get }
}
public enum RejectReason: String, Sendable, Codable { case unknownControl, stepOutOfRange, ratioOutOfRange,
    invalidAmount, budgetExhausted, levelEnded, staleTick, nothingToUndo, nothingToRedo }
public enum RejectCue: String, Sendable, Codable { case shakeDial, lockGear, flashBudget, none }
public struct ActionRejected: Error, Sendable, Equatable { public let reason: RejectReason; public let cue: RejectCue }

public struct RippleClockworkState: Sendable, Equatable {
    public let levelFingerprint: String
    public let settings: ClockSettings
    public let movesSpent: Int
    public let lastTick: Int
    public let status: ClockStatus
    public var fingerprint: String { get }           // excludes lastTick
}
public struct RippleClockworkPlay: Sendable {
    public let level: RippleClockworkLevel
    public private(set) var state: RippleClockworkState
    public init(level: RippleClockworkLevel)
    public mutating func apply(_ action: RippleClockworkAction) -> Result<RippleClockworkState, ActionRejected>
}
```

### Action rules

- **Validation order:** `levelEnded` (solved or failed; undo, redo and restart stay allowed), `staleTick`,
  `unknownControl`, `invalidAmount` (turn: `by` == 0 or |by| > steps; shift: |by| ≠ 1), `stepOutOfRange` (set),
  `ratioOutOfRange` (shift past an end), `budgetExhausted`.
- **Turn** wraps modulo steps and costs 1 move; **set** and **shift** cost 1 move.
- **Commit** judges the settings: `solved`; else `failed(.noMovesLeft)` when the budget is spent, else
  `blocked(reason)`; `certifiedImpossible` levels fail with `.impossible`.
- **Undo and redo** restore snapshots including the status; **restart** returns to the start, is undoable, clears redo.

## RippleClockworkPuzzle.swift

```swift
public struct ClockMove: Sendable, Hashable, Codable { public let control: Int; public let delta: Int }
public struct RippleClockworkPuzzle: PuzzleRules {
    public typealias State = ClockSettings
    public typealias Move = ClockMove                // control: dials 0..<d, then selectors d..<d+s
    public let level: RippleClockworkLevel
    public var rulesID: String { "r03-g02-ripple-clockwork" }
    public init(level: RippleClockworkLevel)
    public func moves(in state: ClockSettings) -> [ClockMove]   // each control: −1, then +1
    public func apply(_ move: ClockMove, to state: ClockSettings) -> ClockSettings?   // nil past a ratio end
    public func isSolved(_ state: ClockSettings) -> Bool       // judge(...).isSolved
}
```
