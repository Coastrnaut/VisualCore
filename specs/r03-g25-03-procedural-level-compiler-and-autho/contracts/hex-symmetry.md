# Contract: lift L1 `HexSymmetry` into VisualCoreMath (R03-G24-03 / R03-G25-03)

One lift for two games (spec clarify Q1; R03-G24-03 clarify Q2): whichever of R03-G24-03 and R03-G25-03 reaches
implement first installs it in its own window; the other adopts it and changes no VisualCore file. The API below is
R03-G24-03's plan draft taken over unchanged (its contract `hex-symmetry.md`), so both gates describe the same
declarations, and the branch letters are the same (A lifts, B adopts, each from its own gate's side). If
R03-G24-03's installed text differs from this page, the installed text wins and T-001 of this gate re-reads the four
members used here (`all`, `apply(_:)`, `formImage(a:b:)`, `mirrored`).

Scratch result at plan (2026-12-26, contract compile outside the repository): the source compiles, the brute-force
test (see §Tests) passes, `check_public_api.py` lists exactly nine added declarations, 0 undocumented.

## Which branch runs

Decided once, at the first implement task, by a read of the tree:

- **Branch A (lift):** `Packages/VisualCore/Sources/VisualCoreMath/HexSymmetry.swift` does not exist at HEAD. This gate
  installs the two files, the nine baseline lines and the README paragraph, runs the lift rows and commits the lift
  before any curriculum file.
- **Branch B (adopt, expected):** the file exists at HEAD, committed by R03-G24-03. This gate runs `lift-present`,
  `lift-signatures` and `host-lift` only, writes nothing under `Packages/VisualCore` or `docs/api`, and skips the
  reference regression (that gate ran it on its lift).
- If the file exists uncommitted, R03-G24-03's lift window is open: this gate waits for its commit with other work
  (tests, contract review), never edits the file and never opens a second window.

## Baseline lines (branch A: exactly +9 / −0)

Other gates lift too, and the count changed twice between the plan and analyze (6,551, 6,560, 6,571). Read it at
T-001 and again in the window, and require +9 / −0, never an absolute number.

```text
VisualCoreMath | func | public func apply(_ cell: HexCell) -> HexCell
VisualCoreMath | func | public func directionIndex(_ index: Int) -> Int
VisualCoreMath | func | public func formImage(a: Int, b: Int) -> (a: Int, b: Int)
VisualCoreMath | init | public init(turns: Int, mirrored: Bool)
VisualCoreMath | let | public let mirrored: Bool
VisualCoreMath | let | public let turns: Int
VisualCoreMath | let | public static let all: [HexSymmetry]
VisualCoreMath | struct | public struct HexSymmetry: Sendable, Hashable
VisualCoreMath | var | public var inverse: HexSymmetry
```

These nine lines equal those of R03-G24-03's contract as a set (compared by script at analyze; that page lists them
in source order, this one sorted).

## Proof of the signatures

`lift-present` finds the struct and `host-lift` runs R03-G24-03's own tests; neither shows that the nine declarations
are these. Two checks do:

1. **`lift-signatures` (branch B).** One `git grep --all-match` over the committed API baseline with nine anchored
   patterns, one per line above. Exit 0 needs all nine; a missing, renamed or retyped declaration gives exit 1. At
   analyze it passed on a baseline with the lift and failed on today's baseline, on a renamed parameter label and on
   each of three single lines removed.
2. **`hexSymmetryHasTheContractSignatures` (both branches, GeodeLocksmithCompilerTests).** A baseline line names its
   module but not its type, so this test binds every member to `HexSymmetry` by a typed reference. It fails to compile
   if one differs, and so breaks `build`:

```swift
let make: (Int, Bool) -> HexSymmetry = HexSymmetry.init(turns:mirrored:)
let all: [HexSymmetry] = HexSymmetry.all
let turns: KeyPath<HexSymmetry, Int> = \.turns
let mirrored: KeyPath<HexSymmetry, Bool> = \.mirrored
let inverse: KeyPath<HexSymmetry, HexSymmetry> = \.inverse
let apply: (HexSymmetry) -> (HexCell) -> HexCell = HexSymmetry.apply(_:)
let direction: (HexSymmetry) -> (Int) -> Int = HexSymmetry.directionIndex(_:)
let form: (HexSymmetry) -> (Int, Int) -> (a: Int, b: Int) = HexSymmetry.formImage(a:b:)
```

If either fails in branch B, the installed text wins (above): the lead compares the page and the source, amends this
page and the calls, and does not edit the VisualCore file.

## `Packages/VisualCore/Sources/VisualCoreMath/HexSymmetry.swift` (proposed)

```swift
/// One of the twelve symmetries of the axial hexagonal lattice about 0.0: the mirror (q, r) → (r, q) when
/// ``mirrored``, then ``turns`` sixth-turns counter-clockwise (`HexCell.rotated(by:)`).
public struct HexSymmetry: Sendable, Hashable {
    /// The sixth-turns applied after the optional mirror, 0 … 5.
    public let turns: Int
    /// Whether the mirror (q, r) → (r, q) is applied first.
    public let mirrored: Bool
    /// `turns` is wrapped to 0 … 5 by `RingTurns.wrapped(_:count:)`. Exact. Cost: O(1).
    public init(turns: Int, mirrored: Bool)
    /// Unmirrored turns 0 … 5, then mirrored turns 0 … 5; the identity first.
    public static let all: [HexSymmetry]
    /// The image of `cell`. Range |q|, |r| ≤ Int.max / 4. Keeps `distance`. Exact. Cost: O(1).
    public func apply(_ cell: HexCell) -> HexCell
    /// The symmetry that undoes this one (a mirrored one is its own inverse).
    public var inverse: HexSymmetry { get }
    /// The index in `HexCell.directions` of the image of `HexCell.directions[index]`:
    /// (index + turns) mod 6, or (1 − index + turns) mod 6 when mirrored.
    public func directionIndex(_ index: Int) -> Int
    /// (a′, b′) with a′·q′ + b′·r′ = a·q + b·r for every cell (q, r) and its image (q′, r′): the half plane
    /// a·q + b·r ≤ d maps onto a′·q + b′·r ≤ d, the bound unchanged. Range |a|, |b| ≤ Int.max / 4.
    public func formImage(a: Int, b: Int) -> (a: Int, b: Int)
}
```

**Direction indices are not normal indices.** The six steps of `HexCell.directions` and the six cut normals of
`GeodeLocksmithGeode.normals` (GeodeLocksmithGeode.swift:77; the same table as `SnowflakeFoundryMould.normals`,
SnowflakeFoundryMould.swift:88) are different lists: under the mirror a step index i goes to 1 − i and a normal index
n to 2 − n (mod 6). Geode Locksmith maps its cut through `formImage`, never through `directionIndex`.

## What each game uses

| Member | Geode Locksmith (this gate) | Snowflake Foundry (R03-G24-03) |
|---|---|---|
| `all` | the twelve images of the geometry key | the twelve images, each with its translations |
| `apply(_:)` | placed crystals, target cells | seeds, target cells |
| `formImage(a:b:)` | the target cut's normal | the bound of each facet normal |
| `mirrored` | tests: ring turns t → −t of a mirrored level | — |
| `inverse`, `directionIndex(_:)` | tests only | its own contract |

## Tests (branch A: `Packages/VisualCore/Tests/VisualCoreMathTests/HexSymmetryTests.swift`, proposed)

The eight tests of R03-G24-03's contract §Tests, taken over unchanged, its image digest pin included: twelve distinct
symmetries with the identity first; `distance` and neighbours kept and the images equal to a literal mirror-and-turn
map over the 37 cells of radius 0 … 3; `inverse`; `directionIndex` against the looked-up image; `formImage` on the six
normals and on (2, −3); wrapped turns; the pinned image digest. The scratch run of this plan covered the same facts
except the digest and the form (2, −3).

## README paragraph (branch A; `Packages/VisualCore/README.md`, after "One more (R03-G21-03)", :674-677)

> One more (R03-G25-03), in VisualCoreMath: `HexSymmetry` (`HexSymmetry.swift`), the twelve symmetries of the axial
> hexagonal lattice about 0.0 (`all`, `apply(_:)`, `inverse`), with the index each gives a unit step
> (`directionIndex(_:)`) and the coefficients it gives a half plane (`formImage(a:b:)`). Lifted for the level keys of
> Geode Locksmith's compiler (R03-G25-03) and Snowflake Foundry's (R03-G24-03). Suite `HexSymmetryTests`.

The paragraph is placed by text, not by line number. It says what the lift is for, not that a compiler already uses it:
the lift is committed before either compiler.
