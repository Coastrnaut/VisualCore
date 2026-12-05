# Contract: DriveTree (VisualCoreMath) and GradientLocksmithCore (R03-G06-01)

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws.

## VisualCoreMath (shared, game-free)

```swift
// DriveTree.swift — a forest of nodes; each node is a root or follows one parent with a smaller index and a sign ±1
public struct DriveTree: Sendable, Hashable {
    public static let maxNodes = 64
    public let parents: [Int?]                            // parents[i] in 0 ..< i, or nil for a root
    public let signs: [Int]                               // ±1; +1 for every root
    public init?(parents: [Int?], signs: [Int])           // nil for unequal counts, more than maxNodes, a parent
                                                          // outside 0 ..< index, a sign not ±1, a root sign ≠ +1
    public var count: Int { get }
    public func root(of node: Int) -> Int                 // precondition: 0 ≤ node < count; O(depth)
    public func depth(of node: Int) -> Int                // links to the root; 0 for a root; O(depth)
    public func sign(of node: Int) -> Int                 // product of the link signs to the root; +1 for a root
    public func followers(of node: Int) -> [Int]          // every node whose chain passes through node, node
                                                          // excluded, ascending; O(count · depth)
    public func turned(_ offsets: [Int], node: Int, by turns: Int, moduli: [Int]) -> [Int]
                                                          // node by turns, follower f by sign(f) · sign(node) · turns,
                                                          // each reduced into 0 ..< moduli[i]; others unchanged.
                                                          // Preconditions: offsets.count == moduli.count == count,
                                                          // every modulus ≥ 1. O(count · depth); no overflow for
                                                          // |turns| below Int.max / 2.
}
```

`DriveTree` is named here for the documented-API check and gets a row in `Packages/VisualCore/README.md` and lines in
`docs/api/visualcore-public-api.txt`.

Moonlit Mechanism (adoption, signatures unchanged):

```swift
public enum MoonlitMechanismTrain {
    public static func distance(_ gears: [MoonlitMechanismGear], _ index: Int) -> Int    // tree.depth(of: index)
    public static func direction(_ gears: [MoonlitMechanismGear], _ index: Int) -> Int   // tree.sign(of: index)
    public static func turned(_ gears: [MoonlitMechanismGear], phases: [Int], by turns: Int) -> [Int]
                                                          // every gear i: mod(phases[i] + tree.sign(of: i) · turns,
                                                          // gears[i].teeth)
}
// tree = DriveTree(parents: gears.map(\.parent), signs: gear 0 → +1, every other gear → −1); a precondition failure
// if it is nil (no committed caller passes such gears: gear 0 is the only root).
```

## GradientLocksmithLevel.swift

```swift
public enum WheelKind: String, Sendable, Codable, CaseIterable { case fixed, free, geared }
public struct LockWheel: Sendable, Equatable, Codable {
    hues: [HueStep], kind: WheelKind, driver: Int?, sign: Int?, start: Int    // driver, sign only for geared
}
public struct LockPin: Sendable, Equatable, Codable { seam: Int, spoke: Int, delta: Int
    public func demand(inner: HueStep) -> HueStep        // inner.adding(delta)
}
public enum GradientLocksmithError: ReasonCodedError, Sendable, Equatable {
    case schema(Int), id(String), sectors(Int), wheels(Int)
    case wheel(index: Int, reason: String)                // "length", "hue", "neighbours", "periodic", "kind",
                                                          // "driver", "sign", "start"
    case core, noFreeWheel
    case drive(wheel: Int, reason: String)                // "range", "nearer", "fixed", "chain"
    case pin(index: Int, reason: String)                  // "count", "seam", "spoke", "delta", "order", "duplicate"
    case fixedSeam(seam: Int, spoke: Int)
    case budget(Int), hold(Int), startSolved, encoding(String)   // "unreadable", "noncanonical"
    public var reasonCode: String { get }                 // "r3-g06.<field>": schema, id, sectors, wheels, wheel,
                                                          // core, free, drive, pin, fixed, budget, hold, start,
                                                          // encoding
}
public struct GradientLocksmithLevel: Sendable, Equatable {
    public static let schema = 1, hold = 8, maxIDLength = 64, maxChain = 4
    public static let sectorRange = 3...12, wheelRange = 2...6, pinRange = 1...60, budgetRange = 1...60
    schema, id, sectors, wheels, pins, budget, hold, certifiedImpossible
    public init(id: String, sectors: Int, wheels: [LockWheel], pins: [LockPin], budget: Int,
                certifiedImpossible: Bool = false) throws(GradientLocksmithError)   // order of plan §Fail-closed
    public static func decode(_ data: Data) throws(GradientLocksmithError) -> GradientLocksmithLevel
    public func canonicalData() -> Data                   // sorted keys, no whitespace, one LF
    public var fingerprint: String { get }                // StableHash.sha256Hex(Array(canonicalData()))
    public var grid: CellGrid { get }                     // CellGrid(rows: wheels.count, columns: sectors)
    public var drives: DriveTree { get }                  // geared → driver with sign; fixed and free are roots
    public var startOffsets: LockOffsets { get }
    public var freeWheels: [Int] { get }                  // ascending
}
```

## GradientLocksmithLock.swift

```swift
public struct LockOffsets: Sendable, Hashable, Codable { public var wheels: [Int] }   // wheel 0 always 0
public enum LockReason: Sendable, Hashable, Codable {
    case pinUnmet(seam: Int, spoke: Int), conflict(seam: Int, spoke: Int)
}
public struct LockPinState: Sendable, Hashable { pin: Int, inner: HueStep, outer: HueStep, holds: Bool }
public struct LockJudgement: Sendable, Equatable {
    pins: [LockPinState], conflicts: [LockReason], reason: LockReason?      // conflicts: seam-major, then spoke
    public var isOpen: Bool { reason == nil }
}
public struct LockViolation: Sendable, Hashable {
    reason: LockReason, constraint: Int                   // pin i → i; seam place (s, p) → pins.count + s · S + p
}
public enum GradientLocksmithLock {
    public static let digestLimit = 4_096
    public static func shown(_ level: GradientLocksmithLevel, offsets: LockOffsets, wheel: Int, spoke: Int) -> HueStep
                                                          // hues[w][(p − r_w) mod S]
    public static func turned(_ level: GradientLocksmithLevel, offsets: LockOffsets, wheel: Int, by direction: Int)
        -> LockOffsets                                    // level.drives.turned(…, moduli: S each)
    public static func judge(_ level: GradientLocksmithLevel, offsets: LockOffsets) -> LockJudgement
    public static func firstViolation(_ level: GradientLocksmithLevel, offsets: LockOffsets,
                                      throughWheel k: Int) -> LockViolation?   // pins and seams among wheels 0 … k
    public static func prefixOffsets(_ level: GradientLocksmithLevel, free values: [Int])
        -> (offsets: LockOffsets, throughWheel: Int)      // values = offsets of the first free wheels, in order
    public static func readoutHash(_ level: GradientLocksmithLevel, offsets: LockOffsets) -> String
                                                          // spokes 0 … S − 1, each core outward, one byte per hue
    public static func judgementDigest(_ level: GradientLocksmithLevel) -> String?   // BFS over puzzle moves in move
                                                          // order; nil above 4,096 boards
    public static func describe(_ level: GradientLocksmithLevel, offsets: LockOffsets, pin: Int) -> String
    public static func describe(_ level: GradientLocksmithLevel, offsets: LockOffsets, wheel: Int) -> String
                                     // kind, offset, driver and sign, and the shorter-way turns from its start
                                     // (RingTurns.distance and plan); the pin form names both hues and glyphs
}
```

## GradientLocksmithPlay.swift

```swift
public enum GradientLocksmithAction: Sendable, Equatable, Codable {
    case turn(wheel: Int, direction: Int, control: String, tick: Int)
    case undo(control: String, tick: Int), redo(control: String, tick: Int)
    case restart(control: String, tick: Int), commit(control: String, tick: Int)
    public var tick: Int { get }
    public var control: String { get }
    public static func controlID(wheel: Int) -> String    // "wheel.<w>"; others "undo", "redo", "restart", "commit"
}
public enum LockRejectReason: String, Sendable, Codable {
    case levelEnded, staleTick, unknownControl /* a wheel outside the lock or a wrong id */, fixedWheel, gearedWheel,
         badDirection, budgetExhausted, nothingToUndo, nothingToRedo
}
public enum LockCue: Sendable, Equatable, Codable {
    case shakeWheel, lockWheel, showDriver(wheel: Int), flashBudget, none
}
public struct ActionRejected: Error, Sendable, Equatable {
    public let reason: LockRejectReason; public let cue: LockCue
}
public enum LockFailure: String, Sendable, Equatable { case noMovesLeft, impossible }
public enum LockStatus: Sendable, Equatable { case playing, solved, blocked(LockReason), failed(LockFailure) }
public struct GradientLocksmithState: Sendable, Equatable {
    levelFingerprint, offsets: LockOffsets, movesSpent, lastTick, status
    public var fingerprint: String { get }                // canonical JSON without lastTick
}
public struct GradientLocksmithPlay: Sendable, Equatable {
    public let level: GradientLocksmithLevel
    public private(set) var state: GradientLocksmithState
    public init(level: GradientLocksmithLevel)
    public var judgement: LockJudgement { get }           // available after every turn (status stays playing)
    public mutating func apply(_ action: GradientLocksmithAction) -> Result<GradientLocksmithState, ActionRejected>
    public static func committedStatus(level: GradientLocksmithLevel, offsets: LockOffsets, movesSpent: Int)
        -> LockStatus                                     // impossible, then solved, then noMovesLeft, then blocked
}
```

## GradientLocksmithPuzzle.swift

```swift
public struct LockMove: Sendable, Hashable, Codable { public let wheel: Int; public let direction: Int }
public struct GradientLocksmithPuzzle: PuzzleRules {
    public let rulesID = "r03-g06-gradient-locksmith"
    public typealias State = LockOffsets
    public typealias Move = LockMove
    public let level: GradientLocksmithLevel
    public init(level: GradientLocksmithLevel)
    public var start: LockOffsets { get }
    public func moves(in state: LockOffsets) -> [LockMove]   // each free wheel in wheel order: +1, then −1
    public func apply(_ move: LockMove, to state: LockOffsets) -> LockOffsets?
                                                          // nil for a wheel that is not free, a direction not ±1,
                                                          // or offsets of another lock size
    public func isSolved(_ state: LockOffsets) -> Bool    // GradientLocksmithLock.judge(…).isOpen
}
```

Fail-closed: every limit is checked at load. Actions validate in the order of FR-R03G0601-008 and return before any
mutation. The judge never traps on a loaded level; offsets of another length give a non-open judgement, never a trap.
