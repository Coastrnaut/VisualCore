# Contract: shared band assembly, Bessel Fountain compiler and curriculum (R03-G07-03)

Every public declaration has `///` documentation giving its range, cost and determinism. Errors use typed throws or
`Result`; no `catch let … as` pattern on a typed-throws call.

## VisualCoreSimulation addition (agent A, shared, game-free)

```swift
// CurriculumBandAssembly.swift
/// One assembled band: the authored values in written order, then the generated ones in the filler's order.
public struct CurriculumBandAssembled<Value: Sendable>: Sendable {
    public let values: [Value]
    public let rejections: [String: Int]      // the filler's totals by reason
    public init(values: [Value], rejections: [String: Int])
}
/// The authored-then-generated band assembly the curriculum compilers shared (research D1).
public enum CurriculumBandAssembly {
    public static func assemble<Value: Sendable, Failure: CurriculumFillFailure>(
        band: Int, shapeCount: Int, perBand: Int, authored: Int, authoredCount: Int, attempts: Int, seed: UInt64,
        as failure: Failure.Type,
        check: (_ index: Int, _ seen: inout Set<String>) throws(Failure) -> Value,
        candidate: (_ random: inout SeededRandom, _ seen: Set<String>) -> Result<CurriculumCandidate<Value>,
                                                                                 CurriculumRejection>
    ) throws(Failure) -> CurriculumBandAssembled<Value>
}
```

Order: `band` outside `0 ..< shapeCount` → `Failure.shape(band: band, reason: "band")`; `authoredCount < (band + 1) ·
authored` → `Failure.manifest("authored")`; for position in `0 ..< authored`, `check(band · authored + position,
&seen)` (its error propagates unchanged; `seen` starts empty); then `CurriculumBandFiller.fill(band:perBand:authored:
attempts:seed:seen:as:candidate:)` with that `seen`; values = the checked values followed by each generated
candidate's `value`. Tests: the order of values and calls, each refusal and its precedence, the `seen` set passed on
(a candidate sees the authored keys), the filler's `exhausted` and `shape` carried through, determinism.

## Adoptions (agents D and E)

`GradientLocksmithCompiler`, `ColorAlchemySpiresCompiler`, `HarmonicArchipelagoCompiler` (agent D),
`PrismSymphonyCompiler`, `RippleClockworkCompiler` (agent E): the body of `compileDetailed` up to `finalEntries`
becomes one `CurriculumBandAssembly.assemble` call with `check: { index, seen in try checkAuthored(manifest.authored[
index], index: index, seen: &seen) }` (wrapped into the game's `Accepted` value or tuple as today) and the game's
candidate closure unchanged. Ripple Clockwork's `ClockCurriculumError` gains `CurriculumFillFailure` conformance in
`RippleClockworkCurriculum.swift` (it already has `exhausted(band:level:rejections:)`). Public API, resources, error
cases, rejection totals and pins unchanged.

## BesselFountainCurriculum.swift (agent C)

```swift
public enum FountainIdea: String, Sendable, Codable, CaseIterable {
    case oneCrown, lower, twoSlots, lid, modeDial, fixedSlot, pumpBinds, trough, wideBasin, practice
}
public struct FountainRecipe: Sendable, Equatable {
    public let rings: Int                // 8, 12 or 16
    public let limit: Int                // 1 … 3
    public let pump: Int                 // 1 … 12
    public let kinds: [SlotKind]         // 1 … 4
    public let modes: [[Int]]            // per slot, strictly increasing in 1 … 5
    public let target: [DrumTerm]        // per slot; fixed slots' target = start
    public let start: [DrumTerm]         // per slot
    public let crowns: [FountainCrown]   // sorted by ring
    public let lids: [FountainLid]       // sorted by (first, last)
    public let slack: Int                // 0 … 10
    public let idea: FountainIdea?
    public let note: String?             // 1 … 80 characters
    public init(...)                     // memberwise
}
public struct FountainBandShape: Sendable, Equatable {
    public let name: String              // 1 … 32 characters
    public let rings: [Int]              // non-empty, each 8, 12 or 16
    public let slots: ClosedRange<Int>   // within 1 … 4
    public let adjustable: ClosedRange<Int>   // within 1 … 4
    public let full: ClosedRange<Int>    // within 0 … 4
    public let modes: ClosedRange<Int>   // full-slot mode counts within 2 … 5 (1 … 1 when full is 0 … 0)
    public let fixed: ClosedRange<Int>   // within 0 … 3
    public let limit: ClosedRange<Int>   // within 1 … 3
    public let binds: Bool               // the pump binds (bands 4–5)
    public let crowns: ClosedRange<Int>  // within 1 … 17
    public let halfWidth: ClosedRange<Int>    // in steps of 32, within 1 … 32
    public let lids: ClosedRange<Int>    // within 0 … 8
    public let moves: ClosedRange<Int>   // within 1 … 32
    public let slack: Int                // 0 … 10
    public let attempts: Int             // 1 … 10,000
    public init(...)                     // memberwise
}
public struct FountainCurriculumManifest: Sendable, Equatable {
    public static let perBand = 20
    public static let authoredPerBand = 2
    public let id: String; public let seed: UInt64; public let shapes: [FountainBandShape]
    public let authored: [FountainRecipe]
    public init(id:seed:shapes:authored:) throws(FountainCurriculumError)   // checks in the order below
    public static let standard: FountainCurriculumManifest   // id "bessel-fountain", spec table, 10 recipes
}
public struct FountainCurriculumEntry: Sendable, Equatable {
    public let index: Int; public let band: Int; public let level: BesselFountainLevel
    public let target: FountainSetting; public let steps: [FountainMove]; public let stepCount: Int
    public let changedSlots: Int; public let raisingSettings: Int
    public let contrast: FountainContrast?; public let idea: FountainIdea?; public let note: String?
    public let palette: String; public let variety: [String: Double]
    public init(...)                     // memberwise
}
public enum FountainCurriculumError: Error, Sendable, Equatable {
    case manifest(String), shape(band: Int, reason: String), recipe(index: Int, reason: String),
         exhausted(band: Int, level: Int, rejections: [String: Int]), schema(Int), digest, resource
    public var reasonCode: String        // "r3-g07.curriculum"
}
extension FountainCurriculumError: CurriculumFillFailure {}
public struct FountainCurriculum: Sendable, Equatable {
    public static let schema = 1
    public static let resourceName = "BesselFountainCurriculum"
    public let id: String; public let seed: UInt64; public let entries: [FountainCurriculumEntry]
    public let rejections: [String: Int]
    public init(id:seed:entries:rejections:)
    public var digest: String { get }    // spec clarification 4, CurriculumText.catalogDigest
    public func encoded() -> Data        // CurriculumDocument with CanonicalJSON.encoder (research D5)
    public static func decode(_ data: Data) throws(FountainCurriculumError) -> FountainCurriculum
    public static func load() throws(FountainCurriculumError) -> FountainCurriculum   // CurriculumText.resourceData
}
```

Manifest checks (in order): id slug ("id", `CurriculumText.isSlug`, 64); 5 shapes ("shapes"); 10 recipes
("authored"); per shape: name, rings, slots, adjustable, full, modes, fixed (adjustable + fixed bounds able to meet
the slot bounds), limit, crowns, halfWidth, lids, moves, slack, attempts (`CurriculumText.isWithin` their bounds);
per recipe: the level initializer's checks with id "bf-key" and budget 60 (reason the refused field's reason code),
the target a board of the level (`BesselFountainPuzzle.isBoard`) that the judgement raises ("target"), the start other
than the target ("start"), slack, an idea, a note.

## BesselFountainCompiler.swift (agent B)

```swift
public enum BesselFountainCompiler {
    public static let workBudget = 2_000_000
    public static func level(from recipe: FountainRecipe, id: String,
                             budget: Int) throws(BesselFountainError) -> BesselFountainLevel
    public static func generate(_ shape: FountainBandShape, band: Int,
                                random: inout SeededRandom) -> FountainRecipe?           // research D2
    public static func repair(_ recipe: FountainRecipe, competitor: [DrumTerm],
                              shape: FountainBandShape) -> FountainRecipe?               // research D3
    public static func accept(_ level: BesselFountainLevel, target: FountainSetting, moves: ClosedRange<Int>,
                              slack: Int) -> Result<FountainWitness, CurriculumRejection>
    public static func geometryKey(_ level: BesselFountainLevel) -> String              // spec clarification 4
    public static func ideas(_ level: BesselFountainLevel, witness: FountainWitness) -> Set<FountainIdea>
    public static func compile(_ manifest: FountainCurriculumManifest) throws(FountainCurriculumError)
        -> FountainCurriculum
    public static func compileBand(_ manifest: FountainCurriculumManifest,
                                   band: Int) throws(FountainCurriculumError) -> [FountainCurriculumEntry]
}
```

Rules: as Gradient Locksmith's compiler. `generate`'s `band` selects the pump rule only through `shape.binds` and the
non-negative crown rings for bands 1–3 (`!shape.binds`). The level budget is steps + slack, capped at 60, so
`level(from:id:budget:)` is called twice per accepted candidate (budget 60 to solve, then the final budget and id).
`accept` checks, in order: the judgement raises the target (`targetFails`), the solver's kind (`trivial`,
`unsolvable`, `undecided`), a certificate (`uncertified`), one raising setting (`ambiguous`), the witness target equal
to `target` (`targetFails`), the steps range (`outOfBand`), steps + slack ≤ 60 (`overBudget`), a contrast
(`noContrast`), `BesselFountainReplay.verify` on the level with its final budget (`unverified`). A thrown
`FountainSolverError` (`budget`, `start`) is `invalidLevel`. The candidate closure repairs while the solver reports
more than one raising setting (`repair` nil → `ambiguous`), then rejects `untaught` when an idea is not introduced by
the band, then `duplicate` when the fingerprint or the geometry key is already in the filler's `seen` set (the
filler only grows `seen`). A generate `nil` is `noCandidate`, a refused level `invalidLevel`. Authored levels use the
same checks with steps 1 … 60, the idea check included; a failing authored recipe throws `.recipe(index:reason:)`
(an idea introduced after its band: reason `untaught`). The band is assembled by
`CurriculumBandAssembly.assemble` with `as: FountainCurriculumError.self`. `compileBand` depends only on the manifest
and the band index, so `compile` equals the concatenation of its 5 bands and the variety plan; a geometry key
repeated across bands throws `exhausted` with `["duplicate": 1]`.

Geometry key: `CanonicalJSON.fingerprint` of `{rings, limit, pump, slots: [{kind, modes, mode, level}] sorted by
(kind raw name, modes, mode, level), crowns, lids}` (id, budget, hold, schema and `certifiedImpossible` left out).

Idea use: spec "Ideas" (`oneCrown` always; `lower` a witness level step of direction −1; `twoSlots` ≥ 2 adjustable
slots; `lid` ≥ 1 lid; `modeDial` a full slot; `fixedSlot` a fixed slot; `pumpBinds` pump < Σ L over adjustable slots
+ Σ |fixed level|; `trough` a crown with high < 0; `wideBasin` 16 rings or 4 slots). Introduction: band 1 `oneCrown`,
`lower`; band 2 `twoSlots`, `lid`; band 3 `modeDial`, `fixedSlot`; band 4 `pumpBinds`, `trough`; band 5 `wideBasin`
(and the `practice` tag).
