# Contract: shared curriculum document, Gradient Locksmith compiler and curriculum (R03-G06-03)

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws or
`Result`; no `catch let … as` pattern on a typed-throws call.

## VisualCoreSimulation addition (agent A, shared, game-free)

```swift
// CurriculumDocument.swift (imports Foundation)
/// Why stored catalog bytes were refused before the game's own checks.
public enum CurriculumDocumentError: Error, Sendable, Equatable {
    case resource          // unreadable JSON, a missing or mistyped field, or a seed that is not canonical hex
    case schema(Int)       // a readable document of another schema (the value found)
}
/// The stored-catalog envelope shared by the curriculum games (research D1).
public struct CurriculumDocument<Entry: Codable & Sendable>: Codable, Sendable {
    public let schema: Int
    public let id: String
    public let seed: String                       // CurriculumText.seedHex of the seed
    public let entries: [Entry]
    public let rejections: [String: Int]
    public let digest: String
    public init(schema: Int, id: String, seed: UInt64, entries: [Entry], rejections: [String: Int], digest: String)
    public var seedValue: UInt64 { get }          // CurriculumText.seed(hex:) of `seed` (checked by decoded)
    public func encoded(using encoder: JSONEncoder) -> Data   // encoder bytes + one 0x0A; precondition on failure
    public static func decoded(_ data: Data, schema: Int) -> Result<CurriculumDocument, CurriculumDocumentError>
}
```

Coding keys: exactly `schema`, `id`, `seed`, `entries`, `rejections`, `digest` (synthesized). `decoded` order:
`{schema}` probe unreadable → `.resource`; probe schema ≠ `schema` → `.schema(n)`; the whole document unreadable →
`.resource`; `CurriculumText.seed(hex:)` nil or `seedHex` of it ≠ the stored text → `.resource`; else `.success`.
Tests: round trip, byte equality with a hand-written fixture, each refusal, the five earlier games' resources
re-encoded byte-identically.

## Adoptions (agents D and E)

`HarmonicHelixCurriculum`, `RippleClockworkCurriculum` (agent D), `PrismSymphonyCurriculum`,
`HarmonicArchipelagoCurriculum`, `ColorAlchemySpiresCurriculum` (agent E): the private `Probe` and
`StoredCurriculum` are removed; `encoded()` builds a `CurriculumDocument<StoredEntry>` and returns
`encoded(using: <the game's current encoder>)`; `decode` switches on `CurriculumDocument<StoredEntry>.decoded(data,
schema: Self.schema)`, maps `.resource` and `.schema(n)` to the game's own cases, then builds entries and checks the
digest as today. Public API, resources, error cases and pins unchanged.

## GradientLocksmithCurriculum.swift (agent C)

```swift
public enum LockIdea: String, Sendable, Codable, CaseIterable {
    case onePin, turnBack, twoWheels, outerSeam, gearWith, gearAgainst, fixedRing, chain, bigLock, practice
}
public struct LockRecipe: Sendable, Equatable {
    public let sectors: Int
    public let paintings: [[Int]]        // per wheel, S hues 0 … 11
    public let kinds: [WheelKind]        // wheel 0 .fixed
    public let drivers: [Int?]           // non-nil exactly for geared wheels
    public let signs: [Int?]             // ±1 exactly for geared wheels
    public let target: [Int]             // per wheel 0 … S − 1, 0 for fixed wheels
    public let pins: [LockPin]           // sorted by (seam, spoke)
    public let start: [Int]              // per wheel; geared wheels in step with their roots
    public let slack: Int                // 0 … 10
    public let idea: LockIdea?
    public let note: String?             // 1 … 80 characters
    public init(...)                     // memberwise
}
public struct LockBandShape: Sendable, Equatable {
    public let name: String              // 1 … 32 characters
    public let sectors: ClosedRange<Int> // within 3 … 12
    public let wheels: Int               // 2 … 6
    public let free: ClosedRange<Int>    // within 1 … 4
    public let geared: ClosedRange<Int>  // within 0 … 4
    public let chain: Int                // 0 … 4 (0 exactly when geared upper is 0)
    public let fixedRings: ClosedRange<Int>   // within 0 … 4
    public let pins: ClosedRange<Int>    // within 1 … 60
    public let moves: ClosedRange<Int>   // within 1 … 30
    public let slack: Int                // 0 … 10
    public let attempts: Int             // 1 … 10,000
    public init(...)                     // memberwise
}
public struct LockCurriculumManifest: Sendable, Equatable {
    public static let perBand = 20
    public static let authoredPerBand = 2
    public let id: String; public let seed: UInt64; public let shapes: [LockBandShape]
    public let authored: [LockRecipe]
    public init(id:seed:shapes:authored:) throws(LockCurriculumError)   // checks in the order below
    public static let standard: LockCurriculumManifest   // id "gradient-locksmith", spec table, 10 recipes
}
public struct LockCurriculumEntry: Sendable, Equatable {
    public let index: Int; public let band: Int; public let level: GradientLocksmithLevel
    public let target: LockOffsets; public let turns: [LockMove]; public let turnCount: Int
    public let changedWheels: Int; public let openingSettings: Int
    public let contrast: LockContrast?; public let idea: LockIdea?; public let note: String?
    public let palette: String; public let variety: [String: Double]
    public init(...)                     // memberwise
}
public enum LockCurriculumError: Error, Sendable, Equatable {
    case manifest(String), shape(band: Int, reason: String), recipe(index: Int, reason: String),
         exhausted(band: Int, level: Int, rejections: [String: Int]), schema(Int), digest, resource
    public var reasonCode: String        // "r3-g06.curriculum"
}
public struct LockCurriculum: Sendable, Equatable {
    public static let schema = 1
    public static let resourceName = "GradientLocksmithCurriculum"
    public let id: String; public let seed: UInt64; public let entries: [LockCurriculumEntry]
    public let rejections: [String: Int]
    public init(id:seed:entries:rejections:)
    public var digest: String { get }    // spec clarification 4, CurriculumText.catalogDigest
    public func encoded() -> Data        // CurriculumDocument with CanonicalJSON.encoder (research D5)
    public static func decode(_ data: Data) throws(LockCurriculumError) -> LockCurriculum
    public static func load() throws(LockCurriculumError) -> LockCurriculum   // CurriculumText.resourceData
}
```

Manifest checks (in order): id slug ("id", `CurriculumText.isSlug`, 64); 5 shapes ("shapes"); 10 recipes
("authored"); per shape: name, sectors, wheels, free, geared, chain, fixedRings (the free + geared + fixed-ring
bounds able to sum to wheels − 1), pins, moves, slack, attempts (`CurriculumText.isWithin` their bounds); per recipe:
the level initializer's checks with id "gl-key" and budget 60 (reason the refused field's reason code), the target a
board of the level (`GradientLocksmithPuzzle.isBoard`) that the judgement opens ("target"), the start other than the
target ("start"), slack, an idea, a note.

## GradientLocksmithCompiler.swift (agent B)

```swift
public enum GradientLocksmithCompiler {
    public static let workBudget = 1_000_000
    public static let maxRepairs = 3
    public static func level(from recipe: LockRecipe, id: String,
                             budget: Int) throws(GradientLocksmithError) -> GradientLocksmithLevel
    public static func generate(_ shape: LockBandShape, random: inout SeededRandom) -> LockRecipe?   // research D2
    public static func repair(_ recipe: LockRecipe, competitor: [Int],
                              maxPins: Int) -> LockRecipe?                // research D3; competitor = free offsets
    public static func accept(_ level: GradientLocksmithLevel, target: LockOffsets, moves: ClosedRange<Int>,
                              slack: Int) -> Result<LockWitness, CurriculumRejection>
    public static func geometryKey(_ level: GradientLocksmithLevel) -> String   // spec clarification 4
    public static func ideas(_ level: GradientLocksmithLevel, witness: LockWitness) -> Set<LockIdea>
    public static func compile(_ manifest: LockCurriculumManifest) throws(LockCurriculumError) -> LockCurriculum
    public static func compileBand(_ manifest: LockCurriculumManifest,
                                   band: Int) throws(LockCurriculumError) -> [LockCurriculumEntry]
}
```

Rules: as Color Alchemy Spires' compiler. The level budget is turns + slack, capped at 60, so `level(from:id:budget:)`
is called twice per accepted candidate (budget 60 to solve, then the final budget and id). `accept` checks, in order:
the judgement opens the target (`targetFails`), the solver's kind (`trivial`, `unsolvable`, `undecided`), a
certificate (`uncertified`), one opening setting (`ambiguous`), the witness target equal to `target` (`targetFails`),
the turns range (`outOfBand`), turns + slack ≤ 60 (`overBudget`), a contrast (`noContrast`),
`GradientLocksmithReplay.verify` on the level with its final budget (`unverified`); the candidate closure rejects
`duplicate` when the fingerprint or the geometry key is already in the filler's `seen` set (plan amendment A2), and an idea
not introduced by the band gives `untaught`. A generate `nil` is `noCandidate`, a refused level `invalidLevel`. Authored levels use the same checks with turns 1 … 60; a failing
authored recipe throws `.recipe(index:reason:)`. `compileBand` depends only on the manifest and the band index, so
`compile` equals the concatenation of its 5 bands and the variety plan; a geometry key repeated across bands throws
`exhausted` with `["duplicate": 1]`. The filler's `exhausted` maps to `LockCurriculumError.exhausted` with the same
values, its `shape` to `.shape(band:reason:)`.

Geometry key: the least, over k in 0 ..< S and c in 0 ..< 12, of `CanonicalJSON.fingerprint` of
`{sectors, wheels: [{hues: hues rotated by k with + c mod 12, kind, driver?, sign?}], pins: [{seam, spoke: (spoke +
k) mod S, delta}] sorted}`; rotating a painting by k means new[(i + k) mod S] = old[i].

Idea use: spec "Ideas" (`onePin` always; `turnBack` a witness turn of direction −1; `twoWheels` ≥ 2 free wheels;
`outerSeam` a pin on seam ≥ 1; `gearWith` a geared sign +1; `gearAgainst` a geared sign −1; `fixedRing` a fixed wheel
other than wheel 0; `chain` a geared wheel whose driver is geared; `bigLock` 6 wheels or S ≥ 11). Introduction: band 1
`onePin`, `turnBack`; band 2 `twoWheels`, `outerSeam`; band 3 `gearWith`, `gearAgainst`; band 4 `fixedRing`, `chain`;
band 5 `bigLock` (and the `practice` tag).
