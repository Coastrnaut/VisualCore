# Contract: six lifted curriculum steps and Polar Waveglass's adoption (R03-G10-03)

Every public declaration has `///` documentation giving its range, cost and determinism. Typed throws or `Result`; no
`catch let … as` on a typed-throws call. Lines at most 120 characters. Proposal until built; public names change only
with an analyze note.

## VisualCoreSimulation (agent A)

```swift
// CurriculumRepair.swift (new)
public enum CurriculumProbe: Sendable, Equatable {
    case settled                                       // unique, not solved, or no goal vector: stop repairing
    case ambiguous(goal: [Int], solutions: [[Int]])    // more than one solving setting, with the certificate's list
}
public enum CurriculumRepair {
    /// Each round: `probe(current)`; a failure is returned unchanged; `.settled` returns `.success(current)`;
    /// `.ambiguous`: when `rounds == maxRounds`, or `CurriculumDraw.competitor(goal:solutions:)` is nil, or
    /// `repair(current, competitor)` is nil → `.failure(CurriculumRejection(reason: "ambiguous"))`; else current =
    /// the repaired recipe, rounds += 1. maxRounds < 0 behaves as 0. Draws no random value.
    public static func repaired<Recipe>(_ recipe: Recipe, maxRounds: Int,
                                        probe: (Recipe) -> Result<CurriculumProbe, CurriculumRejection>,
                                        repair: (Recipe, _ competitor: [Int]) -> Recipe?)
        -> Result<Recipe, CurriculumRejection>
}

// CurriculumDraw.swift (add)
extension CurriculumDraw {
    /// `domains[i].firstIndex(of: values[i])` for every i; nil when the counts differ or any value is missing.
    public static func indices(values: [Int], domains: [[Int]]) -> [Int]?
}

// CurriculumAcceptance.swift (add)
extension CurriculumAcceptance {
    /// kind == .solved and witness != nil: `verdict(summary(w), moves:, slack:, largestBudget:,
    /// replays: { replays(w) })`
    /// → nil gives `.success(w)`, a rejection `.failure`. Otherwise the summary (kind, certified nil, unique false,
    /// targetMatches nil, moveCount 0, hasContrast false) through `verdict` with `replays` never called, falling back
    /// to `CurriculumRejection(reason: kind.rawValue)` (kind .solved without a witness: "unverified").
    public static func accept<Witness>(_ witness: Witness?, kind: CurriculumSolveKind,
                                       summary: (Witness) -> CurriculumSolveSummary, moves: ClosedRange<Int>,
                                       slack: Int, largestBudget: Int,
                                       replays: (Witness) -> Bool) -> Result<Witness, CurriculumRejection>
}

// CanonicalJSON.swift (add)
extension CanonicalJSON {
    /// The smallest (String `<`) of `fingerprint(image)` over `images`; nil when empty.
    public static func leastFingerprint<Value: Encodable>(_ images: [Value]) -> String?
}

// CurriculumBandAssembly.swift (add)
extension CurriculumBandAssembly {
    /// `band(0)`, …, `band(bandCount − 1)` in order; entries concatenated, rejections summed; then, in entry order, a
    /// key already seen throws `Failure.exhausted(band:level:rejections: ["duplicate": 1])` with `position(entry)`.
    /// bandCount < 0 behaves as 0.
    public static func joinBands<Entry, Failure: CurriculumFillFailure>(
        bandCount: Int, as: Failure.Type,
        band: (Int) throws(Failure) -> (entries: [Entry], rejections: [String: Int]),
        key: (Entry) -> String, position: (Entry) -> (band: Int, level: Int)
    ) throws(Failure) -> (entries: [Entry], rejections: [String: Int])
}

// CurriculumStore.swift (new)
public protocol CurriculumStoreFailure: Error {
    static var resource: Self { get }
    static func schema(_ found: Int) -> Self
    static var digest: Self { get }
}
extension CurriculumDocument {
    /// `decoded(data, schema:)`: `.resource` → `Failure.resource`, `.schema(n)` → `Failure.schema(n)`; then
    /// `build(document)` (its error passes through); then `digest(catalog) != document.digest` → `Failure.digest`.
    public static func decodeCatalog<Catalog, Failure: CurriculumStoreFailure>(
        _ data: Data, schema: Int, as: Failure.Type,
        build: (CurriculumDocument<Entry>) throws(Failure) -> Catalog,
        digest: (Catalog) -> String
    ) throws(Failure) -> Catalog
}
```

An enum with `case resource`, `case schema(Int)` and `case digest` satisfies `CurriculumStoreFailure` by an empty
extension (Swift 5.3+ enum-case witnesses).

Tests (`CurriculumLiftTests.swift`, Swift Testing, loops not nested literals): a recipe of `Int` repaired in 0, 1 and
3 rounds; each "ambiguous" exit (round limit, competitor nil because every solution is the goal, repair nil); a probe
failure passed through; `indices` on a match, a missing value and mismatched counts; `accept` for each verdict
reason, with a counting `replays` that is called exactly once and only when every other check passed, and for each
non-solved kind; `leastFingerprint` of 0, 1 and 3 images (order independence); `joinBands` summing rejections and
throwing for a repeated key at the later entry; `decodeCatalog` for unreadable data, schema 2, a digest mismatch, a
build error and success, with a test-only failure enum.

## Polar Waveglass adoption (agent B, after agent A's draft is installed and green)

- `PolarWaveglassCompiler.repaired(_:maxShards:)` keeps its signature and calls `CurriculumRepair.repaired` with
  `maxRounds: maxRepairs` and closures: probe = the level build ("invalidLevel"), the solve ("invalidLevel"),
  `.settled` unless `.solved` with more than one solution, "uncertified" without a certificate, `domainVector` nil →
  `.settled`, else `.ambiguous(goal:solutions:)`; repair = `PolarWaveglassRim.setting(level, values:)` then
  `repair(_:competitor:maxShards:)`. Its `competitor` wrapper stays for its tests.
- `domainVector` reads the values of its variables and calls `CurriculumDraw.indices`.
- `accept` keeps its target and solve checks and calls `CurriculumAcceptance.accept` with the witness of `.solved`.
- `geometryKey` builds its images (admitted rotations × reflection, each with sorted items) and calls
  `CanonicalJSON.leastFingerprint`.
- `compile` calls `CurriculumBandAssembly.joinBands`.
- `PolarCurriculumError` conforms to `CurriculumStoreFailure`; `decode` calls `CurriculumDocument.decodeCatalog`.
- Proof: the existing tests, unchanged, pass (byte equality per band, pinned digest
  `c34251b0571341fe6ac6a13b4bedbef796d04f16912258896bb6b7eee667d15b`, probe, refusals); the package manifest moves only
  in the compiler and curriculum source hashes.
