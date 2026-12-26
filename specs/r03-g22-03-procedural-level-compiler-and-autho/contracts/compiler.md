# Contract: Moire Observatory compiler and curriculum (R03-G22-03)

Proposed public surface of the three new `MoireObservatoryCore` files. Names follow Phase Garden's installed curriculum
(R03-G21-03 `contracts/curriculum.md`, 70 public declarations) with the `MoireObservatory` prefix (plan A12). Every
public declaration carries `///` with range, cost and determinism. Not compiled at plan; the first `build` is the
compile check. Committed declarations cited here were read on 2026-12-26 (plan §Technical Context).

## `MoireObservatoryCurriculum.swift` (agent A)

```swift
/// The ten curriculum ideas (spec §Ideas), in band order; stored as the raw value.
public enum MoireObservatoryIdea: String, Sendable, Codable, CaseIterable {
    case turn, slide, trio, veil, lock, stray, wide, fine, quartet, cluster   // one case per line in source
    /// The 0-based band that introduces the idea (turn, slide 0; trio, veil 1; …; quartet, cluster 4).
    public var band: Int { get }
}

/// One band's draft and acceptance limits (spec §Band shapes, plan A4).
public struct MoireObservatoryBandShape: Sendable, Equatable {
    public let name: String                 // 1 … 32 characters
    public let layers: Int                  // 2 … 4
    public let prelocked: Int               // 0 … layers − 1
    public let mostLocked: Int              // prelocked … layers − 1
    public let sides: ClosedRange<Int>      // within 4 … 12 (both width and height)
    public let periods: ClosedRange<Int>    // within 3 … 6 (period 2 has no unaliased rotation)
    public let targets: ClosedRange<Int>    // within 1 … 8
    public let mostAllowance: Int           // 0 … 8
    public let mostForbidden: Int           // 0 … 8
    public let moves: ClosedRange<Int>     // within 1 … 40
    public let slack: Int                   // 0 … 10, moves.upperBound + slack ≤ 40
    public let attempts: Int                // 1 … 10,000
    public let ideas: [MoireObservatoryIdea] // the band's two ideas, non-empty
    public init(name: String, layers: Int, prelocked: Int, mostLocked: Int, sides: ClosedRange<Int>,
                periods: ClosedRange<Int>, targets: ClosedRange<Int>, mostAllowance: Int, mostForbidden: Int,
                moves: ClosedRange<Int>, slack: Int, attempts: Int, ideas: [MoireObservatoryIdea])
}

/// One authored level: the band, its position (0 or 1), its idea tag, its note and the search index k.
public struct MoireObservatoryRecipe: Sendable, Equatable {
    public let band: Int, position: Int, idea: MoireObservatoryIdea, note: String, search: Int
    public init(band: Int, position: Int, idea: MoireObservatoryIdea, note: String, search: Int)
}

/// The compile input.
public struct MoireObservatoryCurriculumManifest: Sendable, Equatable {
    public static let bandCount: Int          // 5
    public static let perBand: Int            // 20
    public static let authoredPerBand: Int    // 2
    public static let maxNoteLength: Int      // 80
    public static let maxIDLength: Int        // 64
    public static let standard: MoireObservatoryCurriculumManifest   // in +Authored.swift (agent B)
    public let id: String, seed: UInt64, shapes: [MoireObservatoryBandShape], authored: [MoireObservatoryRecipe]
    public init(id: String, seed: UInt64, shapes: [MoireObservatoryBandShape],
                authored: [MoireObservatoryRecipe]) throws(MoireObservatoryCurriculumError)
}

/// One stored level of the catalog.
public struct MoireObservatoryCurriculumEntry: Sendable, Equatable {
    public let index: Int, band: Int, world: Int, tier: Int, slot: Int, attempt: Int, authored: Bool
    public let idea: MoireObservatoryIdea?, note: String?
    public let level: MoireObservatoryLevel          // id mo-NNN, the drawn start, budget moves + slack
    public let target: MoireSetting                  // the hidden setting
    public let moves: [MoireDialEdit]                // the witness edits in order
    public let moveCount: Int, solutionCount: Int, work: Int, repairs: Int
    public let contrast: MoireContrast
    public let ideas: Set<MoireObservatoryIdea>
    public let palette: String, variety: [String: Double]
    public init(…)                                   // memberwise, as Phase Garden's entry
}

/// The 100-level catalog.
public struct MoireObservatoryCurriculum: Sendable, Equatable {
    public static let schema: Int                    // 1
    public static let resourceName: String           // "MoireObservatoryCurriculum"
    public let id: String, seed: UInt64, entries: [MoireObservatoryCurriculumEntry], rejections: [String: Int]
    public init(id: String, seed: UInt64, entries: [MoireObservatoryCurriculumEntry], rejections: [String: Int])
    /// `CurriculumText.catalogDigest` over the id and one line per entry: "<fingerprint> <moveCount> <target.line>".
    public var digest: String { get }
    /// `CurriculumText.resourceData` of the `CurriculumDocument` (sorted keys, no whitespace, one LF).
    public func encoded() -> Data
    /// The decode order of data-model.md §Decoder (S1 … S13); the first failure throws. A stored target line is read
    /// back only when its setting's `MoireSetting.line` equals it (the committed type has no parser).
    public static func decode(_ data: Data) throws(MoireObservatoryCurriculumError) -> MoireObservatoryCurriculum
    /// `Bundle.module` → `decode`; a missing resource throws `.resource`. No solve; at most 1.0 s (host, debug).
    public static func load() throws(MoireObservatoryCurriculumError) -> MoireObservatoryCurriculum
}

/// The typed curriculum error, reason code "r3-g22.curriculum" (spec FR-R03G2203-012).
public enum MoireObservatoryCurriculumError: ReasonCodedError, Sendable, Equatable {
    case manifest(String)                                  // "id", "shapes", "authored"
    case shape(band: Int, reason: String)                  // the field name
    case recipe(index: Int, reason: String)                // "band", "position", "note", "search", "idea", "blocked"
    case exhausted(band: Int, level: Int, rejections: [String: Int])
    case schema(Int)
    case digest
    case resource
}
```

## `MoireObservatoryCurriculum+Authored.swift` (agent B)

`MoireObservatoryCurriculumManifest.standard`: id "moire-observatory", seed 0x0000_2882_fa55_8351, the five shapes of
data-model.md §Band shapes and the ten recipes of data-model.md §Authored (search 20, 19, 0, 6, 4, 7, 263, 0, 6, 7).
Building it uses `try!` only behind a test that the manifest checks pass (as Phase Garden's `standard`).

## `MoireObservatoryCompiler.swift` (agent C)

```swift
public enum MoireObservatoryCompiler {
    public static let maxRepairs: Int     // 16 (CurriculumRepair maxRounds)
    public static let startTries: Int     // 32 (CurriculumDraw.start tries)
    public static let halfWidth: Int      // 1
    public static let mostVeils: Int      // 2 (the draft's veils: 0 … min(2, mostForbidden))
    public static let workBudget: Int     // MoireObservatorySolver.defaultBudget (40,000)
    /// The rotations of `period` that no other rotation aliases, ascending (3: [0, 4]; 4, 5: [0, 2, 4, 6]; 6: 0 … 7).
    public static func unaliasedRotations(period: Int) -> [Int]
    /// The revealing settings of the free layers, in odometer order (research D2): at most 512 products.
    public static func revealing(_ level: MoireObservatoryLevel) -> [MoireSetting]
    /// The geometry key (research D12): least fingerprint of the eight images.
    public static func geometryKey(_ level: MoireObservatoryLevel) -> String
    /// The ideas a level and its witness use (spec §Ideas).
    public static func ideas(_ level: MoireObservatoryLevel, witness: [MoireDialEdit]) -> Set<MoireObservatoryIdea>
    /// The shared acceptance of a solved candidate (`CurriculumAcceptance.accept`, largest budget 40, replay verify).
    public static func accept(_ level: MoireObservatoryLevel, target: MoireSetting, moves: ClosedRange<Int>,
                              slack: Int) -> Result<MoireWitness, CurriculumRejection>
    public static func compile(_ manifest: MoireObservatoryCurriculumManifest)
        throws(MoireObservatoryCurriculumError) -> MoireObservatoryCurriculum
    public static func compileBand(_ manifest: MoireObservatoryCurriculumManifest, band: Int,
                                   seen: Set<String>) throws(MoireObservatoryCurriculumError)
        -> (entries: [MoireObservatoryCurriculumEntry], attempts: Int, rejections: [String: Int])
    public static func compileSlot(_ manifest: MoireObservatoryCurriculumManifest, band: Int, slot: Int,
                                   seen: Set<String>) throws(MoireObservatoryCurriculumError)
        -> MoireObservatoryCurriculumEntry
}
```

`revealing` takes a level (its free layers, targets, forbidden points, allowance and the locked layers' dials), so the
repair builds a carrier-free "mo-probe" value only in tests. Internal (not public): `Draft` (the drawn hidden setting,
targets, veils, allowance, locks), `draft(shape:random:)`, `repaired(_:shape:)`, `started(_:shape:random:)`,
`finish(_:shape:band:start:seen:)` (pre-check, accept, ideas, duplicate in that order), `candidate(shape:band:seed:
seen:)`, `checkAuthored(_:recipe:index:)`, `KeyImage` (fields allowance, forbiddenX, forbiddenY, height, layers,
targetX, targetY, width), `imageDial(_:layer:under:)`. The `accept` form is Phase Garden's
(`PhaseGardenCompiler.swift:692`: `Result<BloomWitness, CurriculumRejection>`, forwarding to an internal overload with
the solver budget), with Moire's types; it builds a `CurriculumSolveSummary` and calls
`CurriculumAcceptance.accept` (`CurriculumAcceptance.swift:109`).

## Package (lead)

`Packages/ExperiencesRound03/Package.swift`, target `MoireObservatoryCore` (lines 146 … 149): add
`resources: [.copy("Resources/MoireObservatoryCurriculum.json")]` (the form of Phase Garden's
line 160). No new dependency, product or target.

## Tests (agents D … H)

| File | Suites and cases (sketch) |
|---|---|
| `MoireObservatoryCompilerTests.swift` | alias pools; draft order on a fixed seed; veils dark; `revealing` = solver certificate on the carrier (first 50 attempts per band); repair tie order; start via `CurriculumDraw.start`; key invariance under the 8 symmetries; mo-061 copies (mirrorColumns, transpose) through `finish` with band 4's shape: band index 3 `duplicate`, band index 2 `untaught` (with band 3's shape `outOfBand`); cx1 (`ambiguous`), cx2, cx3 (`unverified`); manifest and recipe refusals |
| `MoireObservatoryCurriculumTests.swift` | stored = `load()`; `loadTimeIsPrinted` (`PROBE load seconds`, not asserted); `rangeIsUniqueAndProven(range:)` per band; medians 2 … 6; moves non-decreasing; ideas taught; authored tags and notes; world, tier; RECORD digest pin |
| `MoireObservatoryCurriculumPinSetTests.swift` | no pin reads "RECORD"; the digest pin equals the model's digest constant (`ab7c5836…`), so `pin-set` fails on a differing catalog |
| `MoireObservatoryOracleTests.swift` | `PlainBits` count 1 and depth = moves on all 100; `IndependentSky` equal to `PlainBits` (anchored settings, start, target); full `IndependentSky` on levels ≤ 1,024 settings; `certify` by `OracleRange`; the 30 tampers |
| `MoireObservatoryProbeTests.swift` | CI mode (100 per band) and full mode (1,000; `VC_PROBE_FULL=1`); `writeCurriculum` (`VC_WRITE_CURRICULUM=1`) |
| `MoireObservatoryRecompileTests.swift` | `rangeRecompilesByteForByte(range:)`, one `RecompileRange` per band (split after `recompile-measure`) |
