# Contract: GridPoint, StandingMode, PolylineCourse (VisualCoreMath) and HarmonicArchipelagoCore (R03-G04-01)

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws.

## VisualCoreMath (shared, game-free)

```swift
// GridPoint.swift — moved from HarmonicHelixCore and RippleClockworkCore, same coding keys x, y, z
public struct GridPoint: Sendable, Hashable, Codable {
    public let x: Int, y: Int, z: Int
    public init(x: Int, y: Int, z: Int)
    public var vector: Vec3 { get }                       // exact for |coordinate| ≤ 2⁵³
    public static func roundedQuotient(_ value: Int64, _ divisor: Int64) -> Int64   // divisor > 0; half away
                                                                                     // from zero (analysis A1)
}

// StandingMode.swift — A · sin(π n k / M) · cos(θ + n · Ω · t) as two HarmonicKernel terms
public struct StandingMode: Sendable, Hashable, Codable {
    public static let modeRange: ClosedRange<Int> = 1...8
    public static let segmentCounts: [Int] = [8, 16, 32]
    public let mode: Int                                  // n, 1 … 8
    public let amplitude: Int                             // A, even, 2 … 32,768 (grid units)
    public let phase: Int                                 // θ, 0 … 65,535
    public init?(mode: Int, amplitude: Int, phase: Int)   // nil outside the ranges or for an odd amplitude
    public func terms(tick: Int, drift: Int) -> [Harmonic]      // 2 terms: frequency n, amplitude A/2,
                                                                // phases θ_t and (65,536 − θ_t) mod 65,536
    public static func kernelTick(sample k: Int, segments m: Int) -> Int64   // k · 32,768 / m
}

// PolylineCourse.swift — Harmonic Helix's ring and capsule rules, plus the polyline-pair clearance
public struct CourseSphere: Sendable, Hashable { public let centre: GridPoint; public let radius: Int }
public struct CourseCapsule: Sendable, Hashable { public let a: GridPoint, b: GridPoint; public let radius: Int }
public struct CourseContact: Sendable, Hashable { public let segment: Int; public let capsule: Int }
public struct CourseClosePair: Sendable, Hashable { public let first: Int; public let second: Int }
public enum PolylineCourse {
    public static func segments(_ points: [GridPoint]) -> [Segment3]            // precondition: in range
    public static func entry(_ sphere: CourseSphere, segments: [Segment3]) -> Int?   // first inside; uncertain no
    public static func entries(_ spheres: [CourseSphere],
                               segments: [Segment3]) -> (entries: [Int?], inOrder: Bool)
    public static func firstContact(_ capsules: [CourseCapsule], segments: [Segment3]) -> CourseContact?
                                                                                  // segment, then capsule order;
                                                                                  // inside or uncertain
    public static func firstClose(_ a: [Segment3], _ b: [Segment3], clearance: Int,
                                  exemptA: (start: Int, end: Int), exemptB: (start: Int, end: Int))
        -> CourseClosePair?                                                       // nil when clearance is 0
}
```

`GridPoint`, `StandingMode`, `CourseSphere`, `CourseCapsule`, `CourseContact`, `CourseClosePair` and
`PolylineCourse` are named here for the documented-API check, and they get rows in `Packages/VisualCore/README.md`.
Harmonic Helix calls `entries` and `firstContact` in `spiralTick`, with its rings as spheres and its volumes as
capsules. Its `HelixContact` and `HelixJudgement` keep their shape.

## HarmonicArchipelagoLevel.swift

```swift
public struct ArchipelagoIsland: Sendable, Equatable, Codable {
    anchor: GridPoint, amplitude: Int, modes: [Int], startMode: Int, steps: Int, startStep: Int, phase: Int
    var isAdjustable: Bool { get }                        // modes.count > 1 || steps > 1
}
public struct ArchipelagoBridge: Sendable, Equatable, Codable {
    from: Int, to: Int, segments: Int, fixed: [StandingMode]
}
public struct ArchipelagoStone: Sendable, Equatable, Codable { bridge: Int, order: Int, centre: GridPoint, radius: Int }
public struct ArchipelagoVolume: Sendable, Equatable, Codable { a: GridPoint, b: GridPoint, radius: Int }
public struct HarmonicArchipelagoLevel: Sendable, Equatable, Codable {
    public static let schema = 1, hold = 7
    schema, id, islands, bridges, stones, volumes, clearance, drift, budget, hold, certifiedImpossible
    public init(...) throws(HarmonicArchipelagoError)     // validates (order of plan §Fail-closed)
    public static func decode(_ data: Data) throws(HarmonicArchipelagoError) -> HarmonicArchipelagoLevel
    public func canonicalData() -> Data                   // sorted keys, LF, integers only
    public var fingerprint: String { get }                // StableHash.sha256Hex(canonicalData)
}
public struct HarmonicArchipelagoError: Error, Sendable, Equatable { public let code: String; public let field: String }
                                                          // code "r3-g04.<field>"
```

## HarmonicArchipelagoField.swift

```swift
public struct ArchipelagoSettings: Sendable, Hashable, Codable { modes: [Int], steps: [Int] }   // one per island
public enum ArchipelagoReason: Sendable, Hashable, Codable {
    case missedStone(bridge: Int, stone: Int), touchedVolume(bridge: Int, volume: Int)
    case crossing(first: Int, second: Int)
}
public struct ArchipelagoJudgement: Sendable, Equatable {
    heldTicks: Int, failingTick: Int?, entries: [[Int?]], inOrder: [Bool], contact: (bridge, volume)?,
    crossing: CourseClosePair?, reason: ArchipelagoReason?; var isSolved: Bool { heldTicks == 7 }
}
public enum HarmonicArchipelagoField {
    public static func samples(_ level: HarmonicArchipelagoLevel, bridge: Int, settings: ArchipelagoSettings,
                               tick: Int) -> [GridPoint]  // M + 1 points; 0 and M are the anchors
    public static func judge(_ level: HarmonicArchipelagoLevel, settings: ArchipelagoSettings) -> ArchipelagoJudgement
    public static func traceHash(_ level: HarmonicArchipelagoLevel, settings: ArchipelagoSettings) -> String
    public static func judgementDigest(_ level: HarmonicArchipelagoLevel) -> String?   // nil above 4,096 settings
}
```

## HarmonicArchipelagoPlay.swift and HarmonicArchipelagoPuzzle.swift

```swift
public enum HarmonicArchipelagoAction: Sendable, Equatable, Codable {
    case tuneMode(island: Int, by: Int, tick: Int), tunePhase(island: Int, by: Int, tick: Int)
    case setMode(island: Int, index: Int, tick: Int), setPhase(island: Int, step: Int, tick: Int)
    case undo(tick: Int), redo(tick: Int), restart(tick: Int), commit(tick: Int)
    public var controlID: String { get }                  // "island.3.mode", "island.3.phase", "undo", …
}
public struct ActionRejected: Error, Sendable, Equatable {
    public let reason: ArchipelagoRejection; public let cue: ArchipelagoCue
}
public enum ArchipelagoStatus: Sendable, Equatable {
    case playing, solved, blocked(ArchipelagoReason), failed(ArchipelagoFailure)
}
public struct HarmonicArchipelagoPlay: Sendable, Equatable {
    public init(level: HarmonicArchipelagoLevel)
    public mutating func apply(_ action: HarmonicArchipelagoAction) -> Result<ArchipelagoStatus, ActionRejected>
    public var settings: ArchipelagoSettings { get }; public var movesSpent: Int { get }
    public var fingerprint: String { get }                // state fingerprint
}
public struct HarmonicArchipelagoPuzzle: PuzzleRules {
    public let rulesID = "r03-g04-harmonic-archipelago"
    public typealias State = ArchipelagoSettings
    public struct Move: Hashable, Codable, Sendable { island: Int, phase: Bool, by: Int }   // ±1
    // moves(in:): adjustable islands in order; mode −1, mode +1, phase −1, phase +1 (only what the island has)
}
```

Fail-closed: every limit is checked at load. Actions validate in the order of FR-R03G0401-008 and return before any
mutation. The judge never throws on a loaded level.
