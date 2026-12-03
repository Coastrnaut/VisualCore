# Contract: R03-G02-10 public API

Every declaration gets `///` docs and appears in `docs/api/visualcore-public-api.txt` (shared ones) after
`check_public_api.py --update`. No clock, random source or file access in the shared pure types.

## VisualCoreExperience (pure, macOS host and iOS)

```swift
/// The round-three archived acceptance-row and fault-case plan of one game.
public struct ArchivedScenarioPlan: Sendable, Equatable {
    public static let acceptanceRows: Int            // 80
    public static let faultCases: Int                // 50
    public static let reachableLevels: Int           // 5
    public static let conditions: [String]           // 12, "Load/reset" … "iOS compatibility"
    public static let faultKinds: [String]           // 25, "EGL context recreation" … "long procedural scene"
    public let gameCode: String                      // "R03-G02"
    public let levelPrefix: String                   // "rc"
    public let seeds: [String]                       // 80 × 12 lowercase hex
    public init?(gameCode: String, levelPrefix: String, seeds: [String])
    public static func padded(_ number: Int, _ width: Int) -> String
    public static func acceptanceName(_ row: Int) -> String      // "acceptance-01"
    public static func faultName(_ number: Int) -> String        // "fault-01"
    public static func analogLevel(_ number: Int) -> Int         // (n − 1) mod 5 + 1
    public static func condition(_ row: Int) -> String
    public static func archivedLevel(_ row: Int) -> Int          // (13 · r) mod 100 + 1
    public static func faultKind(_ number: Int) -> String
    public static func faultTicks(_ number: Int) -> Int          // 9 · max(n, 0)
    public static func faultArchivedLevel(_ number: Int) -> Int  // (17 · f) mod 100 + 1
    public func levelID(_ number: Int) -> String                 // "rc-001"
    public func acceptanceTitle(_ row: Int) -> String
    public func faultTitle(_ number: Int) -> String
}

/// A scenario being built by play through a core, exactly as the engine plays it.
public struct ScenarioScript<Core: ExperienceCore>: Sendable {
    public enum Expectation: Sendable, Equatable { case accepted, refused }
    public static var acceptedCode: String { get }               // "accepted"
    public let id: ExperienceID
    public private(set) var core: Core
    public private(set) var step: Int
    public private(set) var entries: [ScenarioStep]
    public var recordsDigests: Bool
    public private(set) var broken: Bool
    public init(id: ExperienceID, core: Core)
    public func digest() -> String?
    public mutating func require(_ condition: Bool)
    @discardableResult
    public mutating func send(_ control: String, _ values: [Double] = [], steps: Int = 1,
                              expect: Expectation) -> String
    public mutating func idleUnchanged(_ count: Int)
    public mutating func refusedInjection(_ control: String, _ values: [Double], steps: Int)
    public func expectations(initial: String, probes: [String: String]? = nil) -> ScenarioExpectations?
    public func spec(_ name: String, seed: UInt64, initial: String,
                     probes: [String: String]? = nil) -> ScenarioSpec?
}
```

Fail-closed: `init?` refuses malformed input; a broken script yields no spec; titles of an out-of-range row use "?"
for the seed, as Helix's do.

Byte-identity rule: Helix's titles, names and entries produced through these types equal its R03-G01-10 output;
`acceptanceTitle` and `faultTitle` reproduce Helix's strings exactly for gameCode "R03-G01" and prefix "hh".

## VisualCoreUI (iOS, `@MainActor`)

```swift
/// Shows a UIKit view owned by the caller inside SwiftUI; never updates it.
public struct HostedUIView: UIViewRepresentable {
    public let view: UIView
    public init(_ view: UIView)
}

/// A container that shows one view at a time, pinned to its bounds.
public final class SingleViewHost: UIView {
    public private(set) var shown: UIView?
    public init(identifier: String)                              // accessibilityIdentifier, not an element
    public func install(_ view: UIView, cancel: ((UIView) -> Void)? = nil)  // `cancel` runs on the old view
}
```

## Ripple Clockwork (package `ExperiencesRound03`)

```swift
// Scene
public enum RippleClockworkScenarios {
    public static let manifestSeed: UInt64          // 0
    public static let plan: ArchivedScenarioPlan    // R03-G02, "rc", the 80 archived seeds
    public static func scenarios() -> [ScenarioSpec]
    public static func manifest(for id: ExperienceID) -> ScenarioManifest?
}
public enum RippleClockworkFrameProbes {             // backdrop-top-left, backdrop-bottom-right, "dark"
    public static let probes: [String: String]
}
extension RippleClockworkExperienceCore {
    public static func schemaOneMigrationExample() -> MigrationExample?
}
// Experience (iOS)
public enum RippleClockworkExperience {
    public static let id: ExperienceID?
    @MainActor public static func make(id: ExperienceID, storage: ExperienceStorage, reduceMotion: Bool,
                                       reduceFlashing: Bool) -> any Experience
}
```

The `make` parameter and return types follow `HarmonicHelixExperience.make` exactly (the registry's factory shape).

## Scripts

- `check_package_manifest.py --experience r03-g02.ripple-clockwork [--write] [--root <dir>]`; `EXPERIENCES` rows
  carry `shader_names`; messages unchanged.
- `check_device_rows.py --experience r03-g02.ripple-clockwork`; unchanged.
- `release_check.py` steps `package-manifest-r03-g02`, `device-rows-r03-g02`.
- `ripple_clockwork_regression.py` part `package` (after stills), as Helix's.
