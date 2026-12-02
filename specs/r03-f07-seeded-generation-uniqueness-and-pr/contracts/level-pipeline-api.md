# Contract: level pipeline API (VisualCoreSimulation and VisualCoreTestSupport, R03-F07)

All new types are `Sendable` and `Equatable` where their generic parameters allow it. Every public declaration carries
`///` documentation that states its range, cost and determinism. Errors use typed throws, and each error case maps to
a `reasonCode` (`r3-f07.*`).

## LevelPipeline.swift

```swift
public enum LevelPipelineError: Error, Sendable, Equatable {
    case manifest(String)                                   // r3-f07.manifest
    case band(String)                                       // r3-f07.band
    case exhausted(index: Int, attempts: Int, rejections: [String: Int])   // r3-f07.exhausted
    case catalog(ContentError)                              // r3-f07.catalog
    public var reasonCode: String
}

public struct LevelBand: Sendable, Equatable {
    public let name: String
    public let count: Int                                   // ≥ 1
    public let attempts: Int                                // 1…10,000
    public let budget: FairnessBudget
    public let uniqueness: PuzzleUniqueness
    public init(name: String, count: Int, attempts: Int = 100, budget: FairnessBudget,
                uniqueness: PuzzleUniqueness = .none) throws(LevelPipelineError)
}

public struct LevelManifest: Sendable, Equatable {
    public let id: String
    public let seed: UInt64
    public let bands: [LevelBand]
    public init(id: String, seed: UInt64, bands: [LevelBand]) throws(LevelPipelineError)
    public var levelCount: Int { get }
    public func levelSeed(_ index: Int) -> UInt64           // SeedDerivation.derive(seed, index: UInt64(index))
    public func bandIndex(ofLevel index: Int) -> Int
}

public struct LevelCandidate<Rules: PuzzleRules>: Sendable {
    public let start: Rules.State
    public let solution: [Rules.Move]
    public init(start: Rules.State, solution: [Rules.Move])
}

public struct GeneratedLevel<Rules: PuzzleRules>: Sendable, Equatable {
    public let level: PuzzleLevel<Rules>
    public let certificate: PuzzleCertificate
    public let band: Int
    public let index: Int
    public let attempts: Int
}

public struct LevelGeneration<Rules: PuzzleRules>: Sendable, Equatable {
    public let manifest: LevelManifest
    public let levels: [GeneratedLevel<Rules>]
    public let rejections: [String: Int]                    // totals over all levels
    public let catalog: PuzzleCatalog<Rules>
}

public enum LevelPipeline {
    public static let maxLevels = 1_000
    public static let maxAttempts = 10_000
    public static func generate<R: PuzzleRules>(
        _ manifest: LevelManifest, rules: R,
        make: (inout SeededRandom, _ band: Int, _ index: Int, _ previous: PuzzleLevel<R>?) -> LevelCandidate<R>?
    ) throws(LevelPipelineError) -> LevelGeneration<R>
}
```

Generation rules:

1. For each level i, take attempts k = 0, 1, … up to the band's limit:
   - Seed the random generator with `SeedDerivation.derive(manifest.levelSeed(i), index: UInt64(k))`.
   - Call `make`, passing the previously accepted level, or nil for the first level.
2. A candidate becomes `PuzzleLevel(rulesID: rules.rulesID, start:, solution:, uniqueness: band.uniqueness,
   budget: band.budget, seed: manifest.levelSeed(i))`.
3. The candidate is accepted when `PuzzleValidator.certify` is valid and its identity is new.
4. Otherwise the attempt counts as a rejection, under one of these reasons:
   - `noCandidate`;
   - `invalidLevel`;
   - `duplicate`;
   - the name of the verdict case.
5. The catalog is built from `PuzzleCatalogEntry(level:difficulty: PuzzleDifficulty(certificate:)!)`, in generation
   order.

## LevelWitness.swift

```swift
public enum AlterationResult: String, Sendable, Codable { case broken, notBroken, notApplicable }

public struct AlterationOutcome: Sendable, Equatable, Codable {
    public let name: String
    public let result: AlterationResult
    public init(name: String, result: AlterationResult)
}

public enum LevelWitnessError: Error, Sendable, Equatable {
    case schema(Int)                                        // r3-f07.witness.schema
    case malformed(String)                                  // r3-f07.witness.malformed
    case identity                                           // r3-f07.witness.identity
    case certificate(String)                                // r3-f07.witness.certificate (verdict or field)
    public var reasonCode: String
}

public struct LevelWitness<Rules: PuzzleRules>: Sendable, Equatable {
    public static var schema: Int { 1 }
    public let rulesID: String
    public let identity: String
    public let level: PuzzleLevel<Rules>
    public let seed: UInt64
    public let band: Int
    public let index: Int
    public let solution: [Rules.Move]
    public let shortest: Int
    public let explored: Int
    public let counterexamples: [AlterationOutcome]
    public let varietyHash: String
    public init(generated: GeneratedLevel<Rules>, counterexamples: [AlterationOutcome], varietyHash: String)
    public func encoded() -> Data                           // canonical: sorted keys, LF, one trailing newline
    public static func decode(_ data: Data, rules: Rules) throws(LevelWitnessError) -> LevelWitness
}
```

## LevelProofs.swift

```swift
public struct LevelAlteration<Rules: PuzzleRules>: Sendable {
    public let name: String
    public let apply: @Sendable (PuzzleLevel<Rules>, Rules) -> (level: PuzzleLevel<Rules>, rules: Rules)?
    public init(name: String, apply: @escaping @Sendable (PuzzleLevel<Rules>, Rules) -> (level: PuzzleLevel<Rules>,
                                                                                      rules: Rules)?)
    public static var dropLast: LevelAlteration { get }     // nil when the solution has 1 move
    public static var replaceFirst: LevelAlteration { get } // first move → first other legal move at the start
}

public enum AlterationProof {
    public static let minimumApplicable = 3
    public static func outcomes<R: PuzzleRules>(_ level: PuzzleLevel<R>, rules: R,
                                                alterations: [LevelAlteration<R>]) -> [AlterationOutcome]
    public static func weaknesses(_ outcomes: [AlterationOutcome]) -> [String]   // notBroken names, plus
                                                                                // "applicable<3" if too few apply
}

public enum ProgressionIssue: Sendable, Equatable {
    case bandCount(band: Int, expected: Int, actual: Int)
    case bandBelow(band: Int)                               // mean below the previous band's
    case flat                                               // last band mean not above the first
    case neighbour(index: Int, isDrop: Bool)
    case bandOrder(index: Int)
}

public struct ProgressionReport: Sendable, Equatable {
    public let bandSums: [Int]
    public let bandCounts: [Int]
    public let issues: [ProgressionIssue]
    public var isValid: Bool { get }
}

public enum ProgressionProof {
    public static func check(bands: [Int], shortest: [Int], manifest: LevelManifest,
                             rule: ProgressionRule = .standard) -> ProgressionReport
    public static func check<R: PuzzleRules>(_ generation: LevelGeneration<R>,
                                             rule: ProgressionRule = .standard) -> ProgressionReport
}
```

## LevelVariety.swift

```swift
public enum LevelVarietyError: Error, Sendable, Equatable {
    case spec(String)                                       // r3-f07.variety
    public var reasonCode: String
}

public struct VarietyRange: Sendable, Equatable {
    public let name: String
    public let lower: Double
    public let upper: Double
    public init(name: String, lower: Double, upper: Double) throws(LevelVarietyError)
}

public struct VarietySpec: Sendable, Equatable {
    public let scope: String
    public let palettes: [String]
    public let ranges: [VarietyRange]
    public init(scope: String, palettes: [String], ranges: [VarietyRange]) throws(LevelVarietyError)
}

public struct LevelVariety: Sendable, Equatable {
    public let paletteIndex: Int
    public let paletteID: String
    public let values: [String: Double]
    public let hash: String                                 // ParameterHash.of(scope:seed:paletteID:values:)
}

public enum LevelVarietyPlanner {
    public static func plan(_ spec: VarietySpec, seeds: [UInt64], bands: [Int]) -> [LevelVariety]
    public static func issues(_ varieties: [LevelVariety], spec: VarietySpec, bands: [Int]) -> [String]
}
```

The `issues` check reports any value out of range, any pair of adjacent levels that share a palette, and any band that
uses fewer than min(3, palettes, band count) palettes.

## WitnessFiles.swift (VisualCoreTestSupport)

```swift
public struct WitnessFileDifference: Sendable, Equatable {
    public enum Kind: String, Sendable { case missing, different, extra }
    public let name: String
    public let kind: Kind
}

public enum WitnessFiles {
    public static func fileName(_ index: Int) -> String     // index 0 → "001.witness.json"
    public static func check(directory: URL, witnesses: [Data], rewrite: Bool) throws -> [WitnessFileDifference]
}
```

The `check` function compares each file byte for byte with its witness. An extra file is any other `*.witness.json`
file in the directory. Files are written, or extra files removed, only when `rewrite` is true. The differences it
returns describe the state before any rewrite.
