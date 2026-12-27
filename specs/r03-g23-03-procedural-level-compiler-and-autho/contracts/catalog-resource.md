# Contract: the stored catalog (installed 2026-12-26, commit `7498771c0`)

`AuroraGeode/Core/Resources/AuroraGeodeCurriculum.json`, copied by the target's `resources:` line, read with
`CurriculumText.resourceData(bundle: .module, name: "AuroraGeodeCurriculum")`.

## Form (schema 1)

The shared `CurriculumDocument` (existing) encoded with `CanonicalJSON.encoder` (sorted keys, no whitespace) plus one
LF. Top level: `digest`, `entries`, `id`, `rejections`, `schema`, `seed` (16 lowercase hexadecimal digits). Entry keys:

| Key | Value |
|---|---|
| `attempt`, `band`, `index`, `moveCount`, `repairs`, `slot`, `solutionCount`, `tier`, `work`, `world` | integers |
| `authored` | boolean |
| `contrast` | `{"move": {"direction", "kind", "source"}, "reason": <canonicalText>}` |
| `idea`, `note` | strings, absent when nil |
| `level` | the level's own canonical JSON object as a `StoredJSONValue` |
| `moves` | array of `{"direction", "kind", "source"}` (`AuroraGeodeEdit`'s existing `Codable` form) |
| `palette` | string |
| `target` | the target's `line`, for example "2.4/4,4.3/7" |
| `variety` | object of three numbers |

No certificate is stored.

## Public surface (`AuroraGeodeCurriculum.swift`; `standard` in `AuroraGeodeCurriculum+Authored.swift`)

With the seven functions and two constants of compiler.md this adds 68 public declarations, 140 → 208
(`documented-decls`).

```swift
public enum AuroraGeodeIdea: String, Sendable, Codable, CaseIterable {
    case turn, spill, twin, anchor, bevel, prism, trio, overlap, wide, trek   // one case per line in source
}
public struct AuroraGeodeBandShape: Sendable, Equatable {
    public let name: String; public let sides: ClosedRange<Int>; public let mostCut: Int
    public let sources: ClosedRange<Int>; public let prelocked: ClosedRange<Int>; public let mostLocked: Int
    public let walk: ClosedRange<Int>; public let moves: ClosedRange<Int>; public let slack: Int
    public let attempts: Int; public let ideas: Set<AuroraGeodeIdea>
    public init(name: String, sides: ClosedRange<Int>, mostCut: Int, sources: ClosedRange<Int>,
                prelocked: ClosedRange<Int>, mostLocked: Int, walk: ClosedRange<Int>, moves: ClosedRange<Int>,
                slack: Int, attempts: Int, ideas: Set<AuroraGeodeIdea>)
}
public struct AuroraGeodeRecipe: Sendable, Equatable {
    public let band: Int; public let position: Int; public let idea: AuroraGeodeIdea
    public let note: String; public let search: Int
    public init(band: Int, position: Int, idea: AuroraGeodeIdea, note: String, search: Int)
}
public enum AuroraGeodeCurriculumError: ReasonCodedError, Sendable, Equatable {
    case manifest(String)
    case shape(band: Int, reason: String)
    case recipe(index: Int, reason: String)
    case exhausted(band: Int, level: Int, rejections: [String: Int])
    case schema(Int)
    case digest
    case resource
    public var reasonCode: String          // "r3-g23.curriculum"
}
extension AuroraGeodeCurriculumError: CurriculumFillFailure {}
extension AuroraGeodeCurriculumError: CurriculumStoreFailure {}
public struct AuroraGeodeCurriculumManifest: Sendable, Equatable {
    public static let perBand: Int          // 20
    public static let authoredPerBand: Int  // 2
    public static let bandCount: Int        // 5
    public static let maxNoteLength: Int    // 80
    public static let maxIDLength: Int      // 64
    public let id: String; public let seed: UInt64
    public let shapes: [AuroraGeodeBandShape]; public let authored: [AuroraGeodeRecipe]
    public init(id: String, seed: UInt64, shapes: [AuroraGeodeBandShape],
                authored: [AuroraGeodeRecipe]) throws(AuroraGeodeCurriculumError)
    public static let standard: AuroraGeodeCurriculumManifest
}
public struct AuroraGeodeCurriculumEntry: Sendable, Equatable {    // one `public let` per parameter
    public init(index: Int, band: Int, world: Int, tier: Int, slot: Int, attempt: Int, authored: Bool,
                level: AuroraGeodeLevel, target: AuroraGeodeSetting, moves: [AuroraGeodeEdit], moveCount: Int,
                solutionCount: Int, work: Int, repairs: Int, contrast: AuroraGeodeContrast, idea: AuroraGeodeIdea?,
                note: String?, palette: String, variety: [String: Double])
}
public struct AuroraGeodeCurriculum: Sendable, Equatable {
    public static let schema: Int           // 1
    public static let resourceName: String  // "AuroraGeodeCurriculum"
    public let id: String; public let seed: UInt64
    public let entries: [AuroraGeodeCurriculumEntry]; public let rejections: [String: Int]
    public init(id: String, seed: UInt64, entries: [AuroraGeodeCurriculumEntry], rejections: [String: Int])
    public var digest: String
    public func encoded() -> Data
    public static func decode(_ data: Data) throws(AuroraGeodeCurriculumError) -> AuroraGeodeCurriculum
    public static func load() throws(AuroraGeodeCurriculumError) -> AuroraGeodeCurriculum
}
```

Internal members that tests or the compiler call:

```swift
extension AuroraGeodeCurriculumManifest {
    static let keyID: String                // "ag-key"
    static let keyBudget: Int               // AuroraGeodeLevel.maxBudget
    static func shapeProblem(_ shape: AuroraGeodeBandShape) -> String?
    static func recipeProblem(_ recipe: AuroraGeodeRecipe, index: Int) -> String?
}
extension AuroraGeodeCurriculum {
    static let idPrefix: String             // "ag"
    struct Refusal: CurriculumStoreFailure, Sendable, Equatable {   // one refusal of the checks S0 … S17
        let step: Int; let error: AuroraGeodeCurriculumError
        var name: String                                            // "S0" … "S17"
        static func step(_ step: Int) -> Refusal                    // `.resource` at that step
        static var resource: Refusal                                // S0, called by the shared document code
        static func schema(_ found: Int) -> Refusal                 // S1
        static var digest: Refusal                                  // S17
    }
    struct StoredEntry: Codable, Sendable {                         // the keys of §Form; `idea` and `reason` as text
        init(_ entry: AuroraGeodeCurriculumEntry)
        func entry(at position: Int) throws(Refusal) -> AuroraGeodeCurriculumEntry        // S6 … S15
    }
    static func checked(_ data: Data) throws(Refusal) -> AuroraGeodeCurriculum            // the only decoder
    static func refusal(of data: Data) -> String?                                         // the step's name, or nil
    static func hasDistinctKeys(_ entries: [AuroraGeodeCurriculumEntry]) -> Bool          // S16
    static func witness(_ entry: AuroraGeodeCurriculumEntry) -> AuroraGeodeWitness
    static func resourceBytes() throws(AuroraGeodeCurriculumError) -> Data                // the one `Bundle.module`
}
```

The installed file has further internal members: on the manifest `standardID`, `standardSeed`, `standardShapes`,
`standardAuthored`, `maxNameLength`, `maxFreeSources` and the bounds `sideBounds`, `sourceBounds`, `editBounds`,
`slackBounds`, `attemptBounds`, `searchBounds`; on the catalog `entryCount`, `digestLine(_:)`, `band(of:)`,
`world(of:)`, `setting(line:)` (the strict target parser) and `StoredContrast`. `witness(_:)` puts the entry's whole
work into `searchWork`, with `states` 0 and no certificate, because an entry stores only the sum.

`checked` is `CurriculumDocument<StoredEntry>.decodeCatalog(as: Refusal.self, …)`. `decode` calls it and throws the
refusal's `error`; `refusal(of:)` calls it and returns the refusal's `name`. So there is one order of checks, and the
steps that the shared document code decides (S0, S1, S17) are named by `Refusal`'s own conformance.

## Digest

`CurriculumText.catalogDigest(id: "aurora-geode", lines:)`, one line per entry in order:
`<level.fingerprint> <moveCount> <target.line>`, with the stored level (id `ag-NNN`, budget moves + slack). The pin
comes from `host-core` and `host-core-r2`; `AuroraGeodeCurriculumPinSetTests` asserts that it equals the model's value:
`264830f1b872cc5517af91d4949a0f53836613e8c54d1dcfca7a60e15aae0455`. The first and last lines
(`digestFollowsItsLineFormat`):

```text
a4f88f089cb47c76e312770bc17270de1441bd417526a7b39a0b3e3619752dd1 2 1.2/4
4e4ff147b9b07714d56d733a6107ce0c132c9c894d61a29fdcf5ab510b23b1bf 6 5.2/4,1.2/6,6.3/3
```

## Decode order

`CurriculumDocument.decodeCatalog` (existing, `CurriculumStore.swift:37`) reads the schema first, then the document,
builds, then compares digests. The first failure is thrown; no partial value.

| Step | Refused when | Error |
|---|---|---|
| S0 | unreadable bytes, missing or mistyped field, non-canonical seed | `resource` |
| S1 | schema other than 1 | `schema(n)` |
| S2 | id other than "aurora-geode" | `resource` |
| S3 | entry count other than 100 | `resource` |
| S4 | an entry's band other than position / 20 (with S3 this fixes 20 entries per band) | `resource` |
| S5 | index other than the position, or level id other than `ag-NNN` in order (read before the level is decoded) | `resource` |
| S6 | `AuroraGeodeLevel.decode` refuses the level's canonical bytes | `resource` |
| S7 | `certifiedImpossible` | `resource` |
| S8 | more than 2 free sources | `resource` |
| S9 | target line that does not parse, is not `isBoard`, or is not solved (`isSolved`, which asks `physicalJudge`) | `resource` |
| S10 | witness edits that do not replay to the target | `resource` |
| S11 | `moveCount` other than the number of edits | `resource` |
| S12 | level budget below the moves | `resource` |
| S13 | an idea tag that is none of the ten | `resource` |
| S14 | `authored` other than index mod 20 < 2, or `idea` and `note` not present exactly when `authored` | `resource` |
| S15 | a contrast other than the solver's own, `AuroraGeodeSolver.contrast(_:target:)` (the first legal edit that breaks the target, with its judgement's `canonicalText`) | `resource` |
| S16 | a geometry key shared by two entries | `resource` |
| S17 | digest mismatch | `digest` |

S2 … S5 run first, S4 and S5 each over all entries; then S6 … S15 entry by entry; S16 after all entries. An unknown edit
kind is refused by S0's decoding. Equal "ag-key" fingerprints imply equal keys (the identity image is among the images),
so S16 compares keys only. S10 replays with `PuzzleReplay.replayed` over `AuroraGeodePuzzle`, which carries no budget,
so a budget below the moves reaches S12.

Target text is parsed strictly: the parsed setting's `line` must equal the stored text.

Not checked at load: uniqueness, that the witness is a shortest one, ideas used, band order of moves, goals, world,
tier, variety, attempt, repairs, work, solution count, rejections. Tests prove them (spec §Stored catalog refusals).

Load cost: no solve; S16 builds 48 images for each of the 40 three-source levels, 16 for the 40 two-source and 8 for
the 20 one-source levels, 2,720 level encodings. Budget: `load()` over all 100 entries at most 1.0 s on the host in a
debug build, measured by `load-measure` (`AuroraGeodeCurriculumTests/loadTimeIsPrinted`, `PROBE load`) and never
asserted. Measured: 0.335 s (`load-measure`). A decoder written for the analyze step took 0.34 s, 0.30 s of it in S16.

**Fallback above 1.0 s: not taken** (0.335 s), so `hasDistinctLevels(_:)` and `mirroredCopyFailsTheKeyTest` do not exist
and `decode` refuses all 35 tampers. The plan for that case was: only S16's geometry keys move to a host test. `decode`
then refuses two entries whose levels are equal once rebuilt with id "ag-key" and budget 40 (`hasDistinctLevels(_:)`,
0.004 s in the same run), which still refuses 34 of the 35 tampers; the mirrored ag-063 is refused by the host test
`mirroredCopyFailsTheKeyTest` over the stored entries through `hasDistinctKeys(_:)`. S1 … S15 and S17 stay: the contrast
costs almost nothing, because it is the first legal edit on all 100 levels.

## Writing

`AuroraGeodeProbeTests/writeCurriculum` returns at once unless `VC_WRITE_CURRICULUM=1`. It compiles the whole catalog
(37.7 s in debug, `resource-write`), writes the file beside the source found from `#filePath`, and prints the digest,
whether the model's is equal, the byte count and per-band figures. It and `compileTimeOfTheCatalog` (a whole compile
under `VC_PROBE_FULL=1`, seconds printed) are tool tests, exempt from the 30 s rule and inert in every host, simulator
and CI pass; the write path is run alone under `timeout 540`. The file is never edited by hand. Before the first write
it holds `{}` and one LF, which `load()` refuses with `resource`.

## Tests (`AuroraGeodeCurriculumTests`)

- Catalog facts: 100 entries, 20 per band, ids in order; moves never decrease among generated levels; medians 1, 2,
  3, 4, 5; free sources 1 on 72 and 2 on 28; world and tier; no idea early; authored ideas, "lacks" rule and
  notes. Goals at most 2 per band and distinct keys are in `AuroraGeodeOracleTests/keysAreDistinctAndGoalsAreCapped`.
- Model literals asserted: attempts per band 236, 309, 197, 872, 2,482 (from the generated entries' `attempt` + 1) and
  the stored rejection sums `ambiguous` 2,918, `duplicate` 1, `invalidLevel` 15, `outOfBand` 951, `repeatGoal` 5,
  `shape` 112, `untaught` 4 (4,006 = 4,096 attempts − 90 accepted).
- `loadTimeIsPrinted`: `load()` once, `PROBE load`, no time asserted.
- `encoded()` of the loaded catalog equals the resource bytes.
- `targetTextIsStrict`: six target texts that are not canonical are refused at S9, beside the 35 tampers;
  `untouchedTreeDecodes` and `tampersCoverEveryStep` check the tamper table itself.
- Invalid manifests: one case for each of the 18 checks, each valid but for one value: the manifest's id and its
  numbers of shapes and recipes (a bad id, four shapes, nine recipes), the 11 shape fields and the 4 recipe fields of
  data-model.md (three free sources, `mostLocked` = sources, a note of 81 characters and a recipe out of order among
  them). A recipe whose level lacks its idea is a compile refusal (`AuroraGeodeCompilerTests`).
- 35 tampers, one parameterised case each; each breaks one rule in the stored JSON and names its step:

| Step | Tampers | Count |
|---|---|---|
| S0 | not JSON; missing `entries`; an unknown edit kind; uppercase seed | 4 |
| S1 | schema 0; schema 2 | 2 |
| S2 | another id | 1 |
| S3 | 99 entries; 101 entries | 2 |
| S4 | the bands of ag-020 and ag-021 exchanged (still 20 per band) | 1 |
| S5 | an index out of place; ag-001's level id "ag-1" | 2 |
| S6 | a start that already solves; side 11; a target on an absent facet | 3 |
| S7 | one level flagged | 1 |
| S8 | ag-061 with its only lock removed (three free sources) | 1 |
| S9 | an unparsable target; a target of the wrong source count; a locked source moved; a board that lights another aurora | 4 |
| S10 | the last edit dropped (`moveCount` with it); ag-082's last edit moved to the front (a step onto the locked s2 at (4, 4)); an edit on a locked source | 3 |
| S11 | `moveCount` + 1 | 1 |
| S12 | budget 1 on ag-021 (2 moves; budget 0 would already fail S6) | 1 |
| S13 | an unknown idea tag on ag-001 | 1 |
| S14 | ag-003 marked authored; ag-001 without its note | 2 |
| S15 | another reason; the second breaking edit with its own right reason | 2 |
| S16 | ag-003 copied into ag-004 (index and id kept in order); a mirrored copy of ag-063 in place of ag-064, with target, witness and contrast from a solve of the mirrored level | 2 |
| S17 | one digit of the stored digest; budget + 1 on one level with the old digest | 2 |
| | total | 35 |

Every tamper that still holds entries, but for the two of S17, carries a digest recomputed from its own content (the
fingerprint is the hash of the level's canonical bytes, so a level that no longer decodes has one too); only the named
step can refuse it. All 35 are refused at their named step (`host-core-r3`). A tamper that would trip an
earlier step is built so that all earlier steps pass; the test asserts the error case, and for `resource` also the
step, through an internal `refusal(of:)` that returns the step's name.
