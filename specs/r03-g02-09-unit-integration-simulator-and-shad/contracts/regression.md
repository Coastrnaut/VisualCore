# Contract: regression (R03-G02-09)

Proposals until built.

```swift
// VisualCoreExperience
public struct RegressionFailure: Sendable, Equatable, Comparable {
    public let level: String; public let part: String; public init(level: String, part: String)
    public var text: String }                                   // "level <level> <part>"
public struct GoldenFrame: Sendable, Equatable { public let key: String; public let level: String
    public let tier: Int; public let tick: Int; public let size: Int }
public enum GoldenFrameSet { public static let heroKey: String  // "hero"
    public static func key(level: String, tier: Int) -> String     // "<level>-t<tier>"
    public static func frames(levels: [String], tiers: Int, heroLevel: String, tick: Int, size: Int) -> [GoldenFrame] }
// VisualCoreTestSupport
public enum GoldenManifest { public static let schema: Int        // 1
    public static func isDigest(_ text: String) -> Bool
    public static func parse(_ data: Data) -> Result<[String: Any], GoldenManifestError>
    public static func problems(_ raw: [String: Any], wanted: Set<String>) -> [String]
    public static func mismatches(frames: [(key: String, tier: Int)], digests: [String: String],
                                  pins: [String: String]) -> [String]
    public static func text(_ digests: [String: String]) -> String
    public static func sourceURL(testFile: String, folder: String, name: String) -> URL }
public enum ShaderSourcePins {
    public static func mismatches(_ sources: [(name: String, text: String)], pins: [String: String]) -> [String] }
public struct SessionCheckpoint: Codable, Equatable, Sendable { accessibility, core, frame, name }
public struct SessionTranscript: Codable, Equatable, Sendable { checkpoints, schema
    public func encoded() throws -> Data
    public static func differences(_ session: [SessionCheckpoint], pinned: SessionTranscript,
                                   names: [String]) -> [String] }
public enum FootprintCycles { public static func describe(_ readings: [Int]) -> String
    public static func drifts(_ readings: [Int], bound: Int) -> [String] }
// VisualCoreRendering (iOS)
public enum RenderMemoryCycle { @MainActor public static func run(scene: RenderScene, gpuParts: () -> Int,
    framesBeforeWarning: Int, size: Int, label: String) throws -> [String] }
extension StillImageEncoder { public static func writePNG(_ image: StillImage, name: String, folder: String) throws }
// Ripple
public enum RippleRegression { public static let pinnedCurriculumDigest: String
    public static func check(catalog: ClockCurriculum, digest: String) -> [RegressionFailure] }
public enum ClockGolden { public static let frames: [GoldenFrame] }
```

Scripts: `python3 scripts/ripple_clockwork_regression.py [--only host|sim27|sim26|memory|stills] [--skip-simulator]
[--dry-run]` prints `ripple-clockwork-regression <part>: PASS|FAIL (…)|NOT RUN (…)`, then
`ripple-clockwork-regression: PASS|FAIL`; exit 0 only when every part that should run passed. Helix's command and
output are unchanged.
