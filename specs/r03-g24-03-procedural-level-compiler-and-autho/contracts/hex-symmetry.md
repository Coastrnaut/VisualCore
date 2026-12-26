# Contract: lift L1 `HexSymmetry` into VisualCoreMath (R03-G24-03)

L1 is accepted at clarify (spec §Clarifications, session "clarify", Q2): the twelve symmetries of the axial hexagonal
lattice are lifted game-free into VisualCoreMath by whichever of R03-G24-03 (Snowflake Foundry) and R03-G25-03
(Geode Locksmith) reaches implement first; the other adopts it. On 2026-12-26 both gates are at plan and R03-G25-03
expects to adopt, so this gate expects **Branch A** (it lifts); **Branch B** is fully planned below. The branch is
decided once, at the first implement task, by a read of the tree: `HexSymmetry.swift` absent at HEAD gives A, present
at HEAD gives B; present but uncommitted means that the other gate's lift window is open, and this gate waits for its
commit with other work and never edits the file. R03-G25-03's contract `hex-symmetry.md` lists the same nine
declarations. The source in §L1 compiled in a scratch
copy of `Packages/VisualCore` (Swift 6.4.4, macOS host, debug) and printed the model's image digest (research D1).

## Branch A — this gate lifts (own install-and-commit window, before any curriculum file)

Files (agent A drafts both in a scratch copy; the lead installs):

- `Packages/VisualCore/Sources/VisualCoreMath/HexSymmetry.swift` (new, §L1)
- `Packages/VisualCore/Tests/VisualCoreMathTests/HexSymmetryTests.swift` (new, §Tests)
- `docs/api/visualcore-public-api.txt` (lead, `python3 scripts/check_public_api.py --update`, reviewed to exactly
  the nine lines below, +9 / −0)
- `Packages/VisualCore/README.md` (lead, one paragraph, §README)

No adopter file exists: no game holds a private mirror or turn table of hexagonal cells today (`git grep` for a
mirrored `HexCell(q: … .r, r: … .q)` in `Packages/ExperiencesRound03` finds nothing on 2026-12-26). The HexCell users
(`SnowflakeFoundryCoreTests`, `GeodeLocksmithCoreTests`) are re-run unchanged (`host-shared`).

Run-checks of the window (plan §Run-checks rows 2 … 12): `baseline`, `api-before` (N, read at T-001),
`documented-decls-before` (136), `host-vc`, `documented-api-vc`, `type-check-scan-vc`, `api-lift` (N + 9),
`host-vc-math`, `host-shared`, then the **lift commit** and push after `prepush_scan.py`, then `reference-1` and
`reference-2-x` (from `<clone>`), each alone in the foreground under 540 s.

## Branch B — R03-G25-03 lifted first (this gate adopts)

- No VisualCore, `docs/api` or VisualCore README change in this gate; no reference regression (spec §Canonical
  overrides: the regression runs only if VisualCore changes).
- `lift-present` (`git grep --no-index -c -e "public struct HexSymmetry" --
  Packages/VisualCore/Sources/VisualCoreMath/HexSymmetry.swift`, exit 0) and `lift-lines` (`python3
  scripts/check_public_api.py`, PASS), which proves only that source and baseline agree, whatever the signatures are;
  so the lead compares the nine baseline lines below with the installed ones, one by one, in writing. A signature that
  differs (another name, another argument label, a missing `formImage` or `directionIndex`) is adapted in
  `SnowflakeFoundryCompiler.swift` only; a missing operation the compiler needs is computed from `apply(_:)` inside
  the compiler (the bounds of an image follow from its cells, research D4), never by a second lift.
- `host-vc-math` still runs once (the installed lift's tests pass on this tree).

## Baseline lines (exactly +9 on the count N read at T-001)

```text
VisualCoreMath | struct | public struct HexSymmetry: Sendable, Hashable
VisualCoreMath | let | public let turns: Int
VisualCoreMath | let | public let mirrored: Bool
VisualCoreMath | init | public init(turns: Int, mirrored: Bool)
VisualCoreMath | let | public static let all: [HexSymmetry]
VisualCoreMath | func | public func apply(_ cell: HexCell) -> HexCell
VisualCoreMath | var | public var inverse: HexSymmetry
VisualCoreMath | func | public func directionIndex(_ index: Int) -> Int
VisualCoreMath | func | public func formImage(a: Int, b: Int) -> (a: Int, b: Int)
```

None of the nine lines exists among the VisualCoreMath lines of the baseline at 970312632 (checked line by line), so
none collapses. The tool sorts lines; the order above is the declaration order. N is the count of `api-before` at
T-001; another gate's lift may land before the install, so it is read again there (`api-before-r2`) and the diff is
reviewed to exactly these nine lines. No absolute count is written here: one stood in this contract and equalled the
later baseline without the lift.

## §L1 `Packages/VisualCore/Sources/VisualCoreMath/HexSymmetry.swift` (as compiled in the scratch copy)

```swift
// HexSymmetry — feature R03-G24-03 (or R03-G25-03, whichever implements first; clarify Q2 of both) lift L1
// (contract specs/r03-g24-03-procedural-level-compiler-and-autho/contracts/hex-symmetry.md). The twelve symmetries
// of the axial hexagonal lattice about 0.0 — six sixth-turns, each with or without the mirror (q, r) → (r, q) — that
// Snowflake Foundry's and Geode Locksmith's level compilers key their levels by, lifted game-free into VisualCoreMath
// beside `HexCell` so neither game keeps a private copy (rule 13). Exact integer arithmetic only; standard library
// only.

/// One of the twelve symmetries of the axial hexagonal lattice about 0.0: the mirror (q, r) → (r, q) when
/// ``mirrored``, then ``turns`` sixth-turns counter-clockwise (`HexCell.rotated(by:)`).
///
/// Every symmetry maps neighbours to neighbours and keeps `HexCell.distance`, so a rule that counts neighbours (as
/// Snowflake Foundry's growth does) acts the same on a shape and on its image. Pure and deterministic.
public struct HexSymmetry: Sendable, Hashable {
    /// The sixth-turns applied after the optional mirror, 0 … 5.
    public let turns: Int

    /// Whether the mirror (q, r) → (r, q) is applied first.
    public let mirrored: Bool

    /// The symmetry of `turns` sixth-turns (wrapped to 0 … 5 by `RingTurns.wrapped(_:count:)`, so −1 equals 5)
    /// after the mirror when `mirrored`. Exact. Cost: O(1).
    public init(turns: Int, mirrored: Bool) {
        self.turns = RingTurns.wrapped(turns, count: 6)
        self.mirrored = mirrored
    }

    /// All twelve symmetries: unmirrored turns 0 … 5, then mirrored turns 0 … 5; the identity first. Cost: O(1).
    public static let all: [HexSymmetry] = (0..<12).map { (index: Int) -> HexSymmetry in
        HexSymmetry(turns: index % 6, mirrored: index >= 6)
    }

    /// The image of `cell`: (q, r) → (r, q) when mirrored, then `rotated(by: turns)`.
    ///
    /// Range: |q|, |r| ≤ `Int.max / 4` (as `HexCell`). Keeps `distance` and the neighbour relation. Exact. Cost: O(1).
    public func apply(_ cell: HexCell) -> HexCell {
        let mirroredCell: HexCell = mirrored ? HexCell(q: cell.r, r: cell.q) : cell
        return mirroredCell.rotated(by: turns)
    }

    /// The symmetry that undoes this one: `inverse.apply(apply(c)) == c` for every cell. A mirrored symmetry is its
    /// own inverse; an unmirrored one turns back by `turns`. Exact. Cost: O(1).
    public var inverse: HexSymmetry {
        HexSymmetry(turns: mirrored ? turns : -turns, mirrored: mirrored)
    }

    /// The index in `HexCell.directions` of the image of `HexCell.directions[index]`: (index + turns) mod 6, or
    /// (1 − index + turns) mod 6 when mirrored (the mirror swaps 1.0 and 0.1). `index` is wrapped to 0 … 5 first.
    /// Exact. Cost: O(1).
    public func directionIndex(_ index: Int) -> Int {
        let wrapped: Int = RingTurns.wrapped(index, count: 6)
        return RingTurns.wrapped(mirrored ? 1 - wrapped + turns : wrapped + turns, count: 6)
    }

    /// The coefficients of the image of the half plane a·q + b·r ≤ d: the pair (a′, b′) with a′·q′ + b′·r′ = a·q + b·r
    /// for every cell (q, r) and its image (q′, r′), so the cell lies in the half plane exactly when its image lies in
    /// a′·q + b′·r ≤ d (the bound d is unchanged). Computed on the images of 1.0 and 0.1 under ``inverse``.
    ///
    /// Range: |a|, |b| ≤ `Int.max / 4`. Exact. Cost: O(1).
    public func formImage(a: Int, b: Int) -> (a: Int, b: Int) {
        let back: HexSymmetry = inverse
        let first: HexCell = back.apply(HexCell(q: 1, r: 0))
        let second: HexCell = back.apply(HexCell(q: 0, r: 1))
        return (a: a * first.q + b * first.r, b: a * second.q + b * second.r)
    }
}
```

For Snowflake Foundry's facet normals (1.0, 1.1, 0.1, -1.0, -1.-1, 0.-1 in bound order) `formImage` maps normal i to
normal (i + turns) mod 6, or (2 − i + turns) mod 6 when mirrored — the compiler's bound permutation (spec §Rejection
as a duplicate). Geode Locksmith's spec names the same mirror map [2, 1, 0, 5, 4, 3].

## Tests (`Packages/VisualCore/Tests/VisualCoreMathTests/HexSymmetryTests.swift`, Swift Testing, plain loops)

1. `allHasTwelveDistinctSymmetriesIdentityFirst`: 12 entries; the identity first; 12 distinct by the images of the
   six directions; `Set(all).count == 12`.
2. `imagesKeepDistanceAndNeighbours` (brute force): for each symmetry and each of the 37 cells of radius 0 … 3,
   `distance` kept; for each in-ball neighbour pair, the images are neighbours.
3. `imagesEqualTheLiteralDefinition`: against an in-test literal map (mirror then `rotated()` applied `turns` times).
4. `inverseUndoes`: `inverse.apply(apply(c)) == c` and `apply(inverse.apply(c)) == c` for all 37 cells, all 12.
5. `directionIndexEqualsTheLookedUpImage`: `HexCell.directions[directionIndex(i)] == apply(directions[i])`, i 0 … 5,
   plus wrapped indices −1 and 6.
6. `formImageKeepsEveryForm`: for the six facet normals and for (2, −3), a·q + b·r equals a′·q′ + b′·r′ on all 37
   cells; the normal permutation equals the table above.
7. `initWrapsTurns`: turns −1 → 5, 6 → 0, 13 → 1; `mirrored` kept.
8. `imageDigestIsPinned`: the image text, one line plus LF per symmetry in `all` order, "<t|m><turns> cells <images>
   dirs <indices> forms <pairs>": t unmirrored, m mirrored; the images of the 37 cells in row-major order (r, then q,
   ascending) as `HexCell.text`, space-separated; `directionIndex` of 0 … 5, comma-separated; `formImage` of the six
   facet normals in bound order as "a,b", space-separated. Its UTF-8 bytes hash (`StableHash.sha256Hex`) to
   `4b2d03095bc66259ec01284d068880fd5954d90504944b7f1b5464e72d1be94f` (model and scratch Swift equal).

Every case is microseconds; no case approaches 1 s.

## README paragraph (`Packages/VisualCore/README.md`, Branch A only)

After the "One more (R03-G21-03)" paragraph (`Packages/VisualCore/README.md:674-677`) and before "## Round 4 math
kernels (R04-F03)" (:679), placed by text, not by line number: "One more (R03-G24-03), in VisualCoreMath:
`HexSymmetry` (`HexSymmetry.swift`) holds the twelve symmetries of the axial hexagonal lattice about 0.0 (six
sixth-turns, each with or without the mirror (q, r) → (r, q)), their inverses, the direction permutation and the
image of a half-plane form. It is lifted for the level compilers of Snowflake Foundry and Geode Locksmith, which compare
levels up to these symmetries. Suite `HexSymmetryTests`." (At the lift commit no game code uses it yet, so the
paragraph claims no user.)
