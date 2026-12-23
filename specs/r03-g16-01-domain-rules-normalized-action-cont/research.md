# Research: R03-G16-01 — Color Vaults

Every fact below was read in committed source on 2026-12-23; counts come from the independent Python model of the
spec (1,728 settings of the fixture, every setting of each counterexample).

## S1. A hue on an absorbed arc: lift `HueStep.isOnArc(from:width:)`

- **Decision:** lift `HueStep.isOnArc(from start: HueStep, width: Int) -> Bool` into VisualCoreMath, in its own file
  `HueStep+Arc.swift`: true when (rawValue − start.rawValue) mod 12 < width; false for every width ≤ 0, true for every
  width ≥ 12.
- **Rationale:** the copy check (2026-12-23, `grep` over `Packages/ExperiencesRound0{1,2,3}/*/Core` and
  `Packages/VisualCore/Sources`) found no arc test on the hue ring: Gradient Locksmith's compiler builds explicit
  excluded hue sets, Neon Mosaic Route checks a `hueRange` of the level's own palette. The test is game-free, belongs
  with `HueStep` (R03-G03-01) and is the kind of helper the owner's ruling of 2026-12-03 places in VisualCore; a second
  colour game with a band, a filter or a wedge would otherwise write it again. `HueRing.swift` keeps its single
  writer: the extension goes in its own file.
- **Alternatives rejected:** a private test in the game (against the reuse ruling); a `Set<HueStep>` per filter
  (loses the start-and-width form the level stores and the renderer draws as one wedge); `distance(to:)` from the arc's
  middle (wrong for even widths).

## S2. The walls of a tree: lift `DriveTree.adjacentPairs()`

- **Decision:** lift `DriveTree.adjacentPairs() -> [(lower: Int, higher: Int)]` into VisualCoreMath in its own file
  `DriveTree+Adjacency.swift`: every parent–child pair and every pair of nodes with the same (non-nil) parent, each as
  lower–higher index, sorted by lower then higher. Roots of a forest are not siblings of each other.
- **Rationale:** no shared function lists the neighbour pairs of a tree. `DriveTree` (R03-G06-01) holds the parents and
  gives `followers(of:)`, `root(of:)` and `depth(of:)`, so the vault already uses it for nesting and the nested turn;
  the pairs are the exclusion's walls and the renderer's shared panes later. `SceneGraph` orders siblings for drawing
  only. Clarification 3 makes sibling walls part of the rules, so both kinds come from one place.
- **Alternatives rejected:** pairs written in the game (a second walk of the same parents); parent–child pairs only
  (clarification 3); an adjacency matrix (12 × 12 for at most 21 pairs).

## S3. Hues, light and the nested turn

- **Decision:** the field builds a `DriveTree` with every sign +1 from the level's parents (chamber 0 the only root).
  A chamber's hue is `HueStep(source)` advanced by each gate's shift along its path (chambers in index order, each
  parent earlier); it is lit when its parent is lit and `hue.isOnArc(from: start, width:)` is false. A turn of gate k by
  ±1 steps shift k with `RingTurns.stepped(_:direction:count: 12)`; the tests check that the new hues equal
  `DriveTree.turned(hues, node: k, by: ±1, moduli: [12, …])` of the old ones (FR-R03G1601-004).
- **Rationale:** the path sum is the spec's transfer h = (h_parent + δ) mod 12; the shared turn proves the subtree moves
  together without a second tree walk in the game.

## S4. Settings, constraint form and product search

- **Decision:** one variable per turnable gate (chamber order), domain 12, value the gate's shift. A chamber is decided
  when every turnable gate on its path is decided (chamber 0 and chambers behind pinned gates only are decided at the
  root). `firstViolation` judges decided chambers only: 0 an astray hue target, 1 a leaking dark target, 2 a clash
  between two decided lit neighbours; nil when nothing decided fails. A setting that solves is never refuted; a full
  prefix is refuted exactly when it fails.
- **Model counts** (`ProductSearch` work counts the root and every assignment visited):
  - fixture `r03-g16-fx-small` (variables gates 2, 3, 4): 37 units, 33 dead ends on constraint 0, none on 1 or 2;
    one solution [3, 8, 8];
  - `r03-g16-cx-clash` (gate 3): 13 units, 11 dead ends on 0 and 1 on 2; no solution;
  - `r03-g16-cx-shade` (gate 1): 13 units, 11 on 0; one solution [2];
  - `r03-g16-cx-nest` (gate 2): 13 units, 11 on 0; one solution [1].
- **Alternatives rejected:** judging full settings only (37 against 1,741 units on the fixture: the source asks for
  propagation); a bound on undecided chambers (none is sound: an undecided gate can move any hue).

## S5. Certification with the shared validator

- **Decision:** `PuzzleLevel` with uniqueness `.goal`, maxLength 10 (the fixture's budget). The model gives the
  shortest witness 5 steps with 10 shortest sequences, the farthest setting 18 steps and 1,174 settings within 10
  steps. `PuzzleValidator` saturates its solved and path counts at 2 and stops at maxLength, so it reports shortest 5,
  one solved setting and 2 shortest paths; its explored count is read from the first host run and compared with the
  model's breadth-first count (R03-G14-01 lesson U1).

## S6. Digests and hashes

- **Decision:** the readout hash is the SHA-256 of a fixed text (contract §Texts) through `StableHash`; the judgement
  digest is `ReachableDigest.sha256(from:limit: 4096 …)` over the settings in breadth-first order, nil above 4,096
  settings (more than 3 turnable gates). The fixture's 1,728 settings are inside the limit.
- **Pins:** predicted by the Python model from the contract's canonical bytes before the first build, pinned after two
  agreeing host runs (RECORD pins record an Issue, so a first run fails on purpose), repeated on both simulator
  runtimes once the owner's Developer Tools step is done.

## S7. Independent model

`.autonomy/private/lead-scripts/g1601/` (private lead scripts, not committed) holds the field, the verdict with
switchable exclusion, subtree-darkness, nesting, root-wall, sibling-wall and filter-order rules, the settings
enumeration, the breadth-first search and the product search above. The tests carry their own plain-loop evaluation
(no call to the lifted functions) for the independent comparison of SC-R03G1601-004.

## S8. CI group

- **Decision:** `ColorVaults` joins round-three host group c (core-only targets of R03-G08 … R03-G15).
- **Rationale:** group c holds only core targets; groups a and b carry the full games' scene suites.

## Stale assumptions to verify before implement

- `CanonicalJSON` bytes for the level's integer arrays match the Python model's predicted encoding.
- `PuzzleValidator`'s explored count at maxLength 10 (read from the first run, never assumed).
- `ProductSearch` asks `violated` at the root too (its documentation, read 2026-12-23): a level whose pinned chambers
  already fail is refuted at the root with work 1.
- Developer Tools access is still disabled (`DevToolsSecurity -status`); simulator runs stay held until it is enabled.
