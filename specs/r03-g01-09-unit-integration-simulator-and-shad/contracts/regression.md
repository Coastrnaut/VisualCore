# Contract: regression (R03-G01-09)

Proposals until built.

```swift
// Core
public struct HelixRegressionFailure: Sendable, Equatable, Comparable {
    public let level: String; public let part: String; public var text: String }
public enum HelixRegression {
    public static let pinnedCurriculumDigest: String          // the R03-G01-03 digest
    public static func check(catalog: HelixCurriculum, digest: String) -> [HelixRegressionFailure]
}
// Scene
public struct HelixGoldenFrame: Sendable, Equatable { public let key: String; public let level: String
    public let tier: Int; public let spin: Int; public let size: Int }
public enum HelixGolden { public static let frames: [HelixGoldenFrame]; public static let heroKey: String }
extension HarmonicHelixExperienceCore { public static var qualityTiers: Int /* 4 */; public var qualityTier: Int }
```

Script: `python3 scripts/harmonic_helix_regression.py [--only host|sim27|sim26|memory|stills] [--skip-simulator]
[--dry-run]` prints `harmonic-helix-regression <part>: PASS|FAIL (…)|NOT RUN (…)`, then
`harmonic-helix-regression: PASS|FAIL`, and exits 0 only when all parts that should run passed.
