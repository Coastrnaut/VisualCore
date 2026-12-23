# Research: R03-G23-01 — Aurora Geode

All facts below were read in committed code on 2026-12-23; numbers come from the independent Python model of the
same day (S7). Decisions follow the spec's decisions 1 … 9 and its five clarifications.

## S1. Copy check: one lift, the exact first exit through half-spaces

- **Decision:** add `Packages/VisualCore/Sources/VisualCoreMath/HalfSpace+Ray.swift`, an extension of the existing
  `HalfSpace` (`ExactPolytope.swift`, feature R03-F03: a·x + b·y + c·z ≤ d with Int32 coefficients and Int64 d) with
  three game-free members: `slack(at:)` (d − n·p at a `GridPoint`, exact in `Int128`), `isStrictlyInside(_:planes:)`
  (every slack positive) and `firstExits(from:along:planes:)` (the indices of the planes an integer ray from a point
  meets first, all of them on a tie, compared exactly by cross-multiplication). Its own tests, API-baseline lines and
  README row come with it. The compass ring stays in the kernel.
- **Rationale:** `grep` for HalfSpace, half-plane, firstExit, exit, ray and facet in `Packages/VisualCore/Sources` and
  the twenty-two `Packages/ExperiencesRound03/*/Core` directories finds `HalfSpace` and `ExactPolytope` (cutting a box
  into a polytope, used by `VisualCoreScenes` PolytopeMeshes; Faceted Forge keeps its own `FacetedForgeHalfSpace`) and
  the float `Ray2`/`RayIntersection` (segments, render geometry), but no exact point-in-half-spaces test and no exact
  ray exit; no round-three core lights or walks a convex region. The next four crystal games (Snowflake Foundry R03-G24,
  Geode Locksmith R03-G25, Icy Polyhedron R04-G01 and Crystal Phase Shift R04-G02) all carry the archived state model
  "vertex planes n·x ≤ d; polytope clipping" and the controls "Rotate/cut/exchange crystal solids"
  (`docs/catalog/experience-catalog.json`), so a lattice point inside half-spaces and a ray leaving them would be copied
  there (owner ruling 2026-12-03). The names `slack`, `isStrictlyInside` and `firstExits` are unused on `HalfSpace`
  (grep, 2026-12-23).
- **Alternatives:** keep the exit private (rejected: a likely second copy at R03-G24); a 2D-only half-plane type
  (rejected: `HalfSpace` already exists and a plane with c = 0 is a half-plane; a second type would duplicate it); a
  shared compass ring (rejected: 8 constants, and Snowflake Foundry's six-fold symmetry would not use it).

## S2. Facets, interior, exits and the judgement

- **Decision:** the present facets in compass order are the four sides (E: x ≤ W, N: y ≤ H, W: −x ≤ 0, S: −y ≤ 0)
  and each bevel with a positive cut (NE: x + y ≤ W + H − c, NW: −x + y ≤ H − c, SW: −x − y ≤ −c, SE: x − y ≤ W − c),
  each a `HalfSpace` with c = 0. The interior is every lattice point (0 … W, 0 … H, row-major) strictly inside all of
  them. Band b of a source aimed a runs along compass[`RingTurns.wrapped(a + b − 1, count: 8)`] and leaves through
  `HalfSpace.firstExits` (one facet, two at a corner). A facet's aurora is the mask of the bands it receives. The
  judgement scans facets in compass order and bands 0 … 2: the first target band missing gives `dark(f, b)`; else the
  first band received outside the target gives `stray(f, b)`; else `solved`.
- **Rationale:** an exact first-exit comparison, recomputed from level and setting (12 exits against 8 facets), so
  the state holds only the sources.
- **Alternatives:** a corner exit fails as a glint (rejected at clarify: 5,354 of 5,760 fixture settings would fail);
  stray before dark (rejected at clarify).

## S3. The readout

- **Decision:** the readout holds the present facets with their planes, every source, every band's exit facets, every
  facet's aurora and target, and the physical judgement; the hash covers all of it (contract §Texts).
- **Rationale:** the renderer draws every band, not only the aurora; the hash then fixes the whole crystal.

## S4. Constraint form

- **Decision:** variables are, per free source in order, its aim (domain 8) then its position (an index into the
  interior points, domain the interior count). A source is decided once both are given; locked sources always are.
  Constraint 0 (no two sources share a point) is violated by a prefix when two decided sources share one; constraint
  2 (no stray band) when a decided source sends a band to a facet whose target lacks it; constraint 1 (no dark band)
  only on a full prefix, by the judgement. `firstViolation` on a full assignment is 0 for a collision, else 1 for
  `dark`, 2 for `stray`, nil for `solved`.
- **Rationale:** a decided source keeps its exits in every completion and further sources only add bands, so a stray
  band is never removed; dark needs every source. The model checked agreement with brute force on every full
  assignment and soundness on every prefix of nine levels (all but `r03-g23-wide`): the fixture (4 variables, 2
  solutions), the counterexamples (0 solutions each), solo (1), locked (1), plain (2), bevels (1) and tight (1). The
  `ProductSearch` work counts are read from the first host run, not predicted.

## S5. Certification

- **Decision:** `PuzzleLevel` uniqueness `.none` with maxLength 4: the shortest solution is 4 edits. The two solving
  settings are the same two fans with the sources swapped (`3.1/3,2.1/5` and `2.1/5,3.1/3`), both 4 edits away by 24
  shortest sequences, so `.goal` (exactly one solved state) never holds by design; `.solution` does not either.
- **Rationale:** sources are interchangeable lights, so every solution of a level whose free sources can swap places
  has a mirror. `PuzzleValidator` saturates its solved-state and shortest-path counts at 2, so it reports 2 and 2;
  its explored count is read from the first host run. The fixture's largest move count over reachable settings is 26,
  under the default branching bound.

## S6. Shared pieces used (read in committed code)

`HalfSpace` and `GridPoint` (existing), `RingTurns.wrapped(_:count:)`, `StableHash.sha256Hex`,
`ReachableDigest.sha256(from:limit:line:successors:)` (nil once more than `limit` boards are seen), `CanonicalJSON`,
`CurriculumText.isSlug`, `SnapshotHistory`, `PuzzleRules`, `PuzzleLevel`, `PuzzleValidator.certify`,
`ProductSearch.run`, `RefutationChecker.verify`, `ReasonCodedError` — the signatures Moire Observatory (R03-G22-01)
uses.

## S7. Independent model and pins

`.autonomy/private/lead-scripts/g2301/` (private, never committed): `model.py` (facets, interior, exits, auroras,
judgement, moves, BFS), `levels.py`, `gen.py`, `gen2.py`, `search.py` (level search), `facts.py`, `cx.py`, `clar.py`,
`ccheck.py` (constraint form against brute force) and `pins.py` (validation, canonical bytes, readout, digest).
Predicted before the first build:

| Pin | Value |
|---|---|
| fingerprint `r03-g23-fx-small` | `88677afc9e47b386aef20cde6d72fa52202415a86f73cc883426718a9b458d13` |
| fingerprint `r03-g23-cx-opposite` | `2b58cd70d4500a06105f1f7d0ca3d19eeb2b4b1e11219e48c531a1302672246a` |
| fingerprint `r03-g23-cx-spill` | `f518165de40570db0d33348669eb0f69e1051f85d506835a7b61574ef639318f` |
| fingerprint `r03-g23-cx-collide` | `2bebdce543bd38a3dd3f97a4548fa93e81955381983ba9f1a0a8090135c0ab93` |
| fingerprint `r03-g23-solo` | `5db1dbfedde3e21c7ae66ba2a55c6b3ab7c24a5ce8687b6b380ec11dc5d10b1b` |
| fingerprint `r03-g23-locked` | `36a1ec2d7b168b89d3f692f5d82b0973b9e90fbb033b301392c1d41812b21778` |
| fingerprint `r03-g23-plain` | `6dc329aa582b821a5ba403a3c779ae8cb42ab9b80a66eed288f030a292509e20` |
| fingerprint `r03-g23-bevels` | `20462989c7b4213a7cfaa9ef0bd51ff3e3900c10ce959eff7c142824be00d4b1` |
| fingerprint `r03-g23-wide` | `8c9107b96b6ea805552b9a07a8073d4f7e81e391c911b76ec6799e3101c34829` |
| fingerprint `r03-g23-tight` | `0684c08c7337b9265896ff75a619ec110ad07689703a0b1ef7ca5bacefbd0dd7` |
| readout hash, fixture start | `8c06f5818a039aed26f67962ec1b307a3c4c7bf38162cdebf48d3fb32a7f2eaf` |
| readout hash, fixture solution `3.1/3,2.1/5` | `c21568769c04683684a0c192c94e73307aa98ca6c618055bf0f24fe2db7227e8` |
| judgement digest, `r03-g23-fx-small` | `5f24bf9cda607a65ad32937deb90b3c5b962d797ae7b7644e6b6fbfabe8055a3` |
| judgement digest, `r03-g23-cx-opposite` | `cb6097cb71d19ec4e806a30970c4a80e3209615363dd3d1787ce6f5e69f6700d` |
| judgement digest, `r03-g23-cx-spill` | `cec61f1b0e20eeb5ff35d22acd9558c8cbdb24de73972412b221f50ad0b1e96b` |
| judgement digest, `r03-g23-cx-collide` | `c14fad1759a5e925e59b91e54f9276b9b3b1d70f535a2f3d43d193a6444d7bbb` |
| judgement digest, `r03-g23-solo` | `083d1f85da156759892c4d8f522b3794891ea99b725cc71ccd5dc54736419910` |
| judgement digest, `r03-g23-locked` | `47afadcb4e215e733e0d1c50ff6225ccc42b10bb35def72f31484bff9d9a3068` |
| judgement digest, `r03-g23-plain` | `439ac311cfb8e56c88ff4dda25e3969e6f9c313d6032bbebd50fb11eeba85ec6` |
| judgement digest, `r03-g23-bevels` | `319f23b12cda7cebdae6d82ad3d54600f86ca1e4935d5e080dc0052f7174db63` |
| judgement digest, `r03-g23-tight` | `36bcada51bffd6925b4e0e813e9d4398fc10ca52ca663b1e9a5fc5688ebe34b0` |

The judgement digest of `r03-g23-wide` is nil (4 free sources among 73 interior points). The play chain hash is
computed from the action script once the tests define it and pinned after two agreeing host runs.

## S8. CI

`AuroraGeode` joins the round-three host group c filter in `.github/workflows/ci.yml` (group c holds the core-only
games and ends with `MoireObservatory` today); the run is mirrored locally as `ci-mirror`. The shared tests run in the
existing VisualCore host job (the whole package), so no CI change is needed for them.
