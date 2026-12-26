# Contract: TimeLockLabyrinthCore curriculum and compiler (R03-G20-03)

Public surface compiled at plan as stubs in a scratch copy (`swift build --package-path Packages/ExperiencesRound03
--build-tests` complete; `check_public_api.py --packages Packages/ExperiencesRound03/TimeLockLabyrinth`: 149 → 223
public declarations, undocumented 0). The stub bodies are `preconditionFailure("stub")`; implement replaces them and
adds `///` docs with range, cost and determinism to every declaration (the stubs carry one-line docs only).

Installed in the curriculum commit 093c2787a (2026-12-26): `documented-decls` "public declarations: 223;
undocumented: 0" (149 + 74) and `documented-api` PASS, the 74 lines below unchanged. Their full signatures include
`compileBand(_:band:)`, `compileSlot(_:band:slot:seen:)`, `generate(_:random:)`, `repair(_:competitor:shape:)`,
`accept(_:target:moves:slack:)` and `level(from:id:budget:)`.

## The 74 public declarations (as `check_public_api.py` prints them)

```text
enum | public enum LabyrinthCurriculumError: ReasonCodedError, Sendable, Equatable
enum | public enum LabyrinthIdea: String, Sendable, Codable, CaseIterable
enum | public enum LabyrinthRole: String, Sendable, Codable, CaseIterable
enum | public enum TimeLockLabyrinthCompiler
func | public func encoded() -> Data
func | public static func accept(_ level: TimeLockLabyrinthLevel, target: LabyrinthPatterns, moves: ClosedRange<Int>,
func | public static func compile(_ manifest: LabyrinthCurriculumManifest)
func | public static func compileBand(_ manifest: LabyrinthCurriculumManifest,
func | public static func compileSlot(_ manifest: LabyrinthCurriculumManifest, band: Int, slot: Int,
func | public static func decode(_ data: Data) throws(LabyrinthCurriculumError) -> TimeLockLabyrinthCurriculum
func | public static func generate(_ shape: LabyrinthBandShape,
func | public static func geometryKey(_ recipe: LabyrinthRecipe) -> String
func | public static func ideas(_ level: TimeLockLabyrinthLevel, witness: LabyrinthWitness) -> Set<LabyrinthIdea>
func | public static func level(from recipe: LabyrinthRecipe, id: String,
func | public static func load() throws(LabyrinthCurriculumError) -> TimeLockLabyrinthCurriculum
func | public static func repair(_ recipe: LabyrinthRecipe, competitor: LabyrinthPatterns,
init | public init(columns: Int, rows: Int, route: [Int], gateIndices: [Int], loop: Int, locked: [Int],
init | public init(id: String, seed: UInt64, entries: [LabyrinthCurriculumEntry], rejections: [String: Int])
init | public init(id: String, seed: UInt64, shapes: [LabyrinthBandShape],
init | public init(index: Int, band: Int, world: Int, tier: Int, slot: Int, attempt: Int, authored: Bool,
init | public init(name: String, patterns: [[LabyrinthRole]], loops: [Int], columns: ClosedRange<Int>,
let | public let amplitudes: ClosedRange<Int>
let | public let attempt: Int
let | public let attempts: Int
let | public let authored: Bool
let | public let authored: [LabyrinthRecipe]
let | public let band: Int
let | public let bent: Bool
let | public let columns: ClosedRange<Int>
let | public let contrast: LabyrinthContrast
let | public let entries: [LabyrinthCurriculumEntry]
let | public let hold: ClosedRange<Int>
let | public let idea: LabyrinthIdea?
let | public let ideas: Set<LabyrinthIdea>
let | public let index: Int
let | public let loops: [Int]
let | public let mostLocked: Int
let | public let mostSentinels: Int
let | public let moveCount: Int
let | public let moves: ClosedRange<Int>
let | public let name: String
let | public let note: String?
let | public let palette: String
let | public let patterns: [[LabyrinthRole]]
let | public let rejections: [String: Int]
let | public let repairs: Int
let | public let route: ClosedRange<Int>?
let | public let rows: ClosedRange<Int>
let | public let seed: UInt64
let | public let sentinels: ClosedRange<Int>
let | public let shapes: [LabyrinthBandShape]
let | public let slack: Int
let | public let start: LabyrinthPatterns
let | public let tier: Int
let | public let variety: [String: Double]
let | public let walk: ClosedRange<Int>
let | public let world: Int
let | public static let authoredPerBand: Int
let | public static let bandCount: Int
let | public static let maxIDLength: Int
let | public static let maxNoteLength: Int
let | public static let maxRepairs: Int
let | public static let perBand: Int
let | public static let resourceName: String
let | public static let schema: Int
let | public static let standard: LabyrinthCurriculumManifest
let | public static let workBudget: Int
struct | public struct LabyrinthBandShape: Sendable, Equatable
struct | public struct LabyrinthCurriculumEntry: Sendable, Equatable
struct | public struct LabyrinthCurriculumManifest: Sendable, Equatable
struct | public struct LabyrinthRecipe: Sendable, Equatable
struct | public struct TimeLockLabyrinthCurriculum: Sendable, Equatable
var | public var digest: String
var | public var isLocked: Bool
```

## Internal surface (module-internal; used by tests through `@testable import`)

`TimeLockLabyrinthCompiler`: `HiddenTimeline`, `hiddenTimeline(_:)`, `travel(_:_:through:)`, `closedStart(_:)`,
`closedLevel(_:)`, `build(_:start:id:budget:) throws(TimeLockLabyrinthError)`, `copy(_:adding:locked:start:)`,
`recipe(of:)`, `freeGates(_:)`, `values(_:_:)`, `goal(_:)`, `patterns(_:values:)`, `SentinelPlacement`,
`draft(_:random:)`, `placements(_:traveler:used:axis:amplitude:)`, `sentinelCells(_:grid:through:)`,
`TimelineCount`, `timelines(_:goal:)`, `firstToggle(_:)`, `probeStart(_:)`, `ProbeLevel`, `probeLevel(_:)`,
`probe(_:)`, `catcher(_:competitor:amplitudes:)`, `Repaired`, `repaired(_:shape:maxRounds:)`,
`started(_:walk:random:)`, `precheck(_:target:moves:)`, `accept(_:target:moves:slack:budget:)`, `KeyImage`,
`keyImage(_:under:)`, `seenKeys(of:)`, `introduction(of:)`, `isTaught(_:band:)`, `Accepted`,
`compile(_:onBand:)`, `compileDetailed(_:band:)`, `placed(_:manifest:index:)`, `checkAuthored(_:index:band:seen:)`,
`candidate(_:band:random:seen:)`, `varieties(_:)`, `rebudgeted(_:budget:)`, `varietySpec` (scope "r03-g20"),
`reject(_:)`. `LabyrinthCurriculumManifest`: `keyID` "tl-key", `keyBudget` 40, bounds, `isPattern`,
`shapeProblem`, `recipeProblem`, `standardSeed`, `standardIdeas`, `standardShapes`, `standardAuthored`,
`authoredRecipe(...)`. `TimeLockLabyrinthCurriculum`: `idPrefix` "tl", `world(of:)`, `band(of:)`,
`isAuthored(_:)`, `digestLine(_:)`, `witness(_:)`, `resourceBytes()`, `checkPositions(_:)`,
`toggle(gate:slot:level:)`, `differences(_:from:to:)`, `contrast(move:reason:target:level:)`.

As installed (093c2787a), with these shapes and additional internal helpers:

- `started(_:walk:random:)` returns `Result<LabyrinthRecipe, CurriculumRejection>` (the recipe with its walked
  start), as Pendulum Timeglass's; callers read `.get().start`.
- `Accepted` holds `recipe`, `witness`, `repairs`, `slot`, `attempt` and `kinds` (each repair round's kind,
  "catcher" or "lock"; [] for authored levels) and has `placed(slot:attempt:)`; `Repaired` holds `recipe`,
  `rounds` and `kinds`; `TimelineCount` holds `count`, `competitor` and `timelines`; `ProbeLevel` is an enum
  (`built(level)`, `escaping(patterns)`).
- `accept(_:target:moves:slack:budget:)` judges the target first (`physicalJudge` not `escaped`: "targetFails"),
  then solves; `precheck(_:target:moves:)` gives "undecided", "unsolvable", "ambiguous", "targetFails" or
  "outOfBand" from the counter.
- Compiler constants `maxTimelines` 125, `closedID` "tl-closed", `hiddenLimit` (the level's horizon limit) and the
  idea thresholds `relayGates` 2, `crossfireSentinels` 2, `trioSentinels` 3, `vigilHold` 2, `reachAmplitude` 3,
  `cycleLoop` 5; helpers `indices(routeCount:gateIndices:loop:patterns:through:)`,
  `vector(free:gateCount:loop:patterns:)`, `oneHot(_:slot:)`, `corridor(_:grid:)`, `sentinels(_:)`,
  `finalEntries(_:band:ordered:)` and `entry(_:band:index:accepted:authored:varieties:)`.
- Manifest: `maxNameLength` 32, the bounds as named constants (`patternBounds` … `attemptBounds`, attempts
  1 … 10,000), `routeProblem(_:longest:)`, `pattern(_:)` and `patterns(_:)`. Curriculum: the stored forms
  `StoredMove`, `StoredContrast` and `StoredEntry`.

## Package (`Packages/ExperiencesRound03/Package.swift`, lead)

The `TimeLockLabyrinthCore` target (lines 160 … 163 at 52381eece; 163 … 166 at 64756e575) gains
`resources: [.copy("Resources/TimeLockLabyrinthCurriculum.json")]`, as `PendulumTimeglassCore` has. No other change.
The line and a `{}` bootstrap resource enter the working tree before the first build (`Bundle.module` exists only
for a target with resources); both are committed in the curriculum commit (analyze A3). As executed: the hunk at
`Package.swift:168-169` (the `path:` line gains a comma and the `resources:` line follows) is the only
`Package.swift` change of 093c2787a.

## Tests (one agent per file)

| File | Suites and parameterized cases |
|---|---|
| `TimeLockLabyrinthCurriculumTests.swift` | manifest checks (at least 6 refusals naming the first bad value, US5 AC1; `recipe(index:reason: "ambiguous")` for counterexample 2 as a recipe, AC3), `exhaustedBandReportsCounts` (attempts 1: band index and counts by reason, no partial catalog, AC2), digest pin through `checkDigestPin` (never fails on RECORD), decoder tampers D1 … D17 (30; `PROBE curriculum-p1-entry <id>` found from the resource), `rangeIsUniqueAndProven(range:)` × 9 ranges, counter = solver on every stored level, keys and fingerprints distinct, ideas taught, authored notes, `bandEqualsFreshCompile(band:)` (bands 0 … 3 through `compileBand`; band 4 likewise if `probe` measures it under 30 s, else by the `ProofRange` slot ranges through `compileSlot`, the seen set being the band's stored slots before each), `slotEqualsFillOne(band:)` (one generated slot per band through `CurriculumBandFiller.fillOne` from the stored earlier slots), `firstBandCompilesIdenticallyTwice`, `otherSeedChangesFirstBand` (US2 AC2: authored equal, a generated level differs), `witnessesPlayThroughCommit` (US1 AC2: the stored toggles through `TimeLockLabyrinthPlay`, then commit, give `solved` within the budget), `generatedMovesRise` (SC-006) |
| `TimeLockLabyrinthCurriculumPinSetTests.swift` | `noDigestIsRecord` |
| `TimeLockLabyrinthOracleTests.swift` | `plainOraclesAndCertifyAgree(range:)` × 9 ranges (plain count 1, plain depth = moves, `certify` valid with `FairnessBudget(minLength: 1, maxLength: moves, maxBranching: 48, nodeBudget: FairnessBudget.maxNodes)`); `plainOraclesReadTheFlaggedFixture` (control on the committed `cxFlag()`: plain count 1, plain depth 1). No counter-against-solver test here (removed at integration; `TimeLockLabyrinthCompilerTests` owns it) |
| `TimeLockLabyrinthCompilerTests.swift` | draft order, `travel` = column 0 of `steps(closed, p)`, closed level never escapes, L1-keyed images, catcher order = L2 order, counter = solver on 40 probe levels per band (band 5 in two cases of 20), counterexamples 1 … 3, the mirrored, transposed and relisted copies of authored 7 (`duplicate` in band 4, `untaught` in band 3; SC-003), the reason `closed` never met over the sampled drafts (F5), R03-G20-01/02 pins unchanged via `LabyrinthFixtures.checkPin` |
| `TimeLockLabyrinthProbeTests.swift` | `probeBand(probe:)` over `ProbeCase` (CI: 6 cases, positions 2 … 5 per band through `compileSlot`, band index 4 as 2…3 and 4…5; `VC_PROBE_FULL=1`: 8 cases, 1,000 attempts per band, band index 4 in four ranges of 250), `probeListsEveryPromisedField`, `writeCurriculum` (`VC_WRITE_CURRICULUM=1`) |

`ProofRange` (band, slots) with `testDescription` "band b slots x…y": bands 0 … 3 slots 0…19; band 4 slots 0…3, 4…7,
8…11, 12…15, 16…17, 18…19 (16…19 split at reconcile: 12.8 s serially, 32 … 39 s under parallel runs). The plain helpers
are `LabyrinthSolverFixtures.plainCount` (`TimeLockLabyrinthSolverTests.swift:217`) and
`TimeLockLabyrinthSolverTests.plainNearestDepth` (:423).

As installed (60 tests in 5 suites: Compiler 30, Curriculum 24, Probe 3, Oracle 2, CurriculumPinSet 1;
`host-core-r3` "Test run with 173 tests in 13 suites passed"):

- Curriculum: bands 0 … 3 through `bandEqualsFreshCompile(band:)` (arguments `wholeBands`); band 4, compiled in
  20.13 s at `resource-write` (not under 20 s), through `lastBandSlotsEqualFreshCompile(range:)` over the five band-4
  `ProofRange` slices (`sliceRanges`), authored positions through `checkAuthored`; `slotEqualsFillOne(band:)` at
  position 6 (`fillOneSlot`); the counter against the solver on every stored level inside
  `rangeIsUniqueAndProven(range:)` (arguments `proofRanges`); `tamperedCopiesAreRefused` holds the 30 tampers
  (`tamperCount`), D9 being P3; `stored` is a `Result` decoded once per process.
- Compiler: `counterEqualsTheSolver(range:)` over `LabyrinthCounterRange.all` (bands 0 … 3 probe levels 0…39,
  band 4 0…19 and 20…39); `acceptReachesItsReasons` expects `accept(cx-swap, "00")` = `targetFails` (the target is
  judged first) and, in the same test, `precheck(cx-swap, "00")` = `unsolvable` (`precheckReachesItsReasons`
  reaches `unsolvable` on cx-hold).
  `LabyrinthCompilerFixtures` also holds `probeSeed(band:attempt:)`, `probeCases(band:range:)` (with
  `LabyrinthProbeCase`) and `shape(_:attempts:)` besides the frozen names.
